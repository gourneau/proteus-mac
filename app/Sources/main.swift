// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 Joshua Gourneau
//
// Proteus Scroll: a menu bar app that turns the Byowave Proteus's stick into an
// analog scroll wheel at the press of its mode button. See Engine.swift.

import AppKit
import Combine
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let engine = Engine.shared
    private let live = Live.shared
    private var settingsWindow: NSWindow?
    private var setupWindow: NSWindow?
    private var watchers = Set<AnyCancellable>()
    private var shownIcon: (action: StickAction, ready: Bool)?

    func applicationDidFinishLaunching(_ note: Notification) {
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        engine.onLayerChange = { layer in Feedback.layerChanged(layer) }
        engine.layersEdited()
        live.objectWillChange
            .sink { [weak self] in DispatchQueue.main.async { self?.updateIcon() } }
            .store(in: &watchers)
        Prefs.shared.$layers
            .sink { [weak self] _ in DispatchQueue.main.async { self?.engine.layersEdited(); self?.updateIcon() } }
            .store(in: &watchers)

        // 1.2.0 saved a wrong (off-center) window position; forget it.
        for name in ["ProteusScrollSettings", "ProteusScrollSetup"] {
            UserDefaults.standard.removeObject(forKey: "NSWindow Frame \(name)")
        }

        PointerFreeze.thaw()   // in case the app stopped mid-scroll last time
        engine.refresh()
        updateIcon()
        // Permissions get granted in System Settings while we run, and the dongle
        // comes and goes, so keep checking.
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.engine.refresh() }
        RunLoop.main.add(timer, forMode: .common)

        // Displays come and go (and get rearranged); keep our windows on a screen.
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                                               object: nil, queue: .main) { [weak self] _ in
            for w in [self?.settingsWindow, self?.setupWindow].compactMap({ $0 }) where w.isVisible {
                Screens.keepOnScreen(w)
            }
        }

        runUpdateCheck(userAsked: false)
        let daily = Timer(timeInterval: 3600, repeats: true) { [weak self] _ in self?.runUpdateCheck(userAsked: false) }
        RunLoop.main.add(daily, forMode: .common)

        if !live.inputMonitoring || !live.accessibility || UserDefaults.standard.bool(forKey: "showSetup") { showSetup() }
        else if UserDefaults.standard.string(forKey: "startPane") != nil { showSettings() }
    }

    func applicationWillTerminate(_ note: Notification) {
        engine.releaseCommand()   // never leave ⌘ held down
        PointerFreeze.thaw()      // and never leave the Proteus's pointer frozen
    }

    /// Look for a newer release: when asked, or once a day if allowed.
    @objc func checkForUpdates() { runUpdateCheck(userAsked: true) }

    func runUpdateCheck(userAsked: Bool) {
        let d = UserDefaults.standard
        if !userAsked {
            guard Prefs.shared.checkUpdates,
                  Date().timeIntervalSince1970 - d.double(forKey: "lastUpdateCheck") > 86_400 else { return }
        }
        live.updateStatus = "Checking…"
        Updates.check { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let newer):
                d.set(Date().timeIntervalSince1970, forKey: "lastUpdateCheck")
                self.live.update = newer
                self.live.updateStatus = newer.map { "Version \($0.version) is available." } ?? "You're up to date."
            case .failure:
                self.live.updateStatus = "Couldn't reach GitHub. Try again later."
            }
        }
    }

    /// Save the new version's zip in Downloads and show it in Finder.
    @objc func downloadUpdate() {
        guard let release = live.update else { NSWorkspace.shared.open(Updates.releasesPage); return }
        live.updateStatus = "Downloading \(release.version)…"
        Updates.download(release) { [weak self] result in
            switch result {
            case .success(let file):
                self?.live.updateStatus = "Saved to Downloads. Quit Proteus Scroll, open the zip and drag the new app into Applications."
                NSWorkspace.shared.activateFileViewerSelecting([file])
            case .failure:
                self?.live.updateStatus = "Couldn't download it. Opening the release page instead."
                NSWorkspace.shared.open(release.page)
            }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        live.ready ? showSettings() : showSetup()
        return false
    }

    private func updateIcon() {
        let state = (action: live.action, ready: live.ready && live.connected)
        guard shownIcon == nil || shownIcon! != state else { return }
        shownIcon = state
        statusItem.button?.image = MenuIcon.image(action: state.action, ready: state.ready)
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let status = !live.ready ? "Needs setup"
            : !live.connected ? "Proteus not connected"
            : "Proteus connected"
        menu.addItem(withTitle: status, action: nil, keyEquivalent: "")
        menu.addItem(.separator())
        for (i, layer) in Prefs.shared.layers.enumerated() {
            let it = item(menu, layer.name, #selector(chooseLayer(_:)), key: "")
            it.tag = i
            it.state = i == engine.layerIndex ? .on : .off
            it.image = NSImage(systemSymbolName: layer.stick.symbol, accessibilityDescription: nil)
        }
        menu.addItem(.separator())
        if !live.ready { item(menu, "Finish setup…", #selector(openSetup), key: "") }
        if let update = live.update {
            item(menu, "Download Update \(update.version)", #selector(downloadUpdate), key: "")
        }
        item(menu, "Settings…", #selector(openSettings), key: ",")
        item(menu, "Setup & permissions…", #selector(openSetup), key: "")
        menu.addItem(.separator())
        item(menu, "Check for Updates…", #selector(checkForUpdates), key: "")
        item(menu, "Quit Proteus Scroll", #selector(NSApplication.terminate(_:)), key: "q").target = NSApp
    }

    @discardableResult
    private func item(_ menu: NSMenu, _ title: String, _ action: Selector, key: String) -> NSMenuItem {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    @objc private func chooseLayer(_ sender: NSMenuItem) { engine.setLayer(sender.tag) }
    @objc private func openSettings() { showSettings() }
    @objc private func openSetup() { showSetup() }

    // MARK: Windows

    private func showSettings() {
        if settingsWindow == nil {
            let w = window("Proteus Scroll Settings", SettingsView(openSetup: { [weak self] in self?.showSetup() }),
                           resizable: true)
            w.setContentSize(NSSize(width: 900, height: 640))
            w.contentMinSize = NSSize(width: 760, height: 520)
            w.toolbarStyle = .unified
            settingsWindow = w
        }
        engine.previewing = true
        present(settingsWindow!)
    }

    private func showSetup() {
        if setupWindow == nil {
            let w = window("Proteus Scroll Setup", SetupView(close: { [weak self] in self?.setupWindow?.close() }),
                           resizable: true)
            // Big enough to show all three steps at once, but never taller than the screen.
            let visible = Screens.underPointer()?.visibleFrame.height ?? 900
            w.setContentSize(NSSize(width: 700, height: min(860, visible - 60)))
            w.contentMinSize = NSSize(width: 600, height: 480)
            setupWindow = w
        }
        present(setupWindow!)
    }

    private func window<V: View>(_ title: String, _ view: V, resizable: Bool) -> NSWindow {
        let host = NSHostingController(rootView: view)
        host.sceneBridgingOptions = [.title, .toolbars]
        // We size the window ourselves; otherwise SwiftUI resizes it after it's been
        // centered, which leaves it small and off-center.
        host.sizingOptions = []
        let w = NSWindow(contentViewController: host)
        w.title = title
        w.styleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
        if resizable { w.styleMask.insert(.resizable) }
        w.titlebarAppearsTransparent = true
        w.isReleasedWhenClosed = false
        w.delegate = self
        return w
    }

    /// Opening a window centers it on the display the pointer is on, at its final
    /// size. If it's already open, it just comes to the front where it is.
    private func present(_ w: NSWindow) {
        if w.isVisible { Screens.keepOnScreen(w) } else { Screens.center(w, on: Screens.underPointer()) }
        // A menu bar app is hidden from ⌘Tab and the Dock. While a window is open, show up
        // there like a normal app, so you can switch back to it.
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
        w.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ note: Notification) {
        let closing = note.object as? NSWindow
        if closing === settingsWindow { engine.previewing = false }
        // Last window closed: back to living only in the menu bar.
        let stillOpen = [settingsWindow, setupWindow].contains { $0 != nil && $0 !== closing && $0!.isVisible }
        if !stillOpen { DispatchQueue.main.async { NSApp.setActivationPolicy(.accessory) } }
    }

    /// Input Monitoring takes effect only after the app restarts.
    static func relaunch() {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", "sleep 0.7; /usr/bin/open \"$0\"", Bundle.main.bundlePath]
        try? p.run()
        NSApp.terminate(nil)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
