// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 Joshua Gourneau
//
// How a mode change is shown: menu bar icons, the pop-up badge, Aurora Glass, a sound.

import AppKit

enum MenuIcon {
    /// A thumbstick seen from above: a ring with a cap (pointer mode), or a ring with
    /// up and down chevrons (scroll mode). The ring is dashed while not ready.
    static func image(scroll: Bool, ready: Bool) -> NSImage {
        let img = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.set()
            let ring = NSBezierPath(ovalIn: NSRect(x: 1.75, y: 1.75, width: 14.5, height: 14.5))
            ring.lineWidth = 1.5
            if !ready { ring.setLineDash([2.2, 1.8], count: 2, phase: 0) }
            ring.stroke()
            if scroll {
                let p = NSBezierPath()
                p.lineWidth = 1.7; p.lineCapStyle = .round; p.lineJoinStyle = .round
                p.move(to: NSPoint(x: 5.8, y: 10.4)); p.line(to: NSPoint(x: 9, y: 13.4)); p.line(to: NSPoint(x: 12.2, y: 10.4))
                p.move(to: NSPoint(x: 5.8, y: 7.6)); p.line(to: NSPoint(x: 9, y: 4.6)); p.line(to: NSPoint(x: 12.2, y: 7.6))
                p.stroke()
            } else {
                NSBezierPath(ovalIn: NSRect(x: 5.25, y: 5.25, width: 7.5, height: 7.5)).fill()
            }
            return true
        }
        img.isTemplate = true
        img.accessibilityDescription = scroll ? "Proteus Scroll: scroll mode" : "Proteus Scroll: pointer mode"
        return img
    }

    /// The icon for the current mode, including the volume action.
    static func image(on: Bool, action: StickAction, ready: Bool) -> NSImage {
        guard on, action == .volume else { return image(scroll: on, ready: ready) }
        let config = NSImage.SymbolConfiguration(pointSize: 14, weight: .medium)
        let img = NSImage(systemSymbolName: "speaker.wave.2.circle", accessibilityDescription: "Proteus Scroll: volume mode")!
            .withSymbolConfiguration(config)!
        img.isTemplate = true
        return img
    }
}

enum Aurora {
    static let paths = [
        "/Applications/AuroraGlass.app/Contents/MacOS/aurora",
        NSHomeDirectory() + "/Applications/AuroraGlass.app/Contents/MacOS/aurora",
        NSHomeDirectory() + "/.local/bin/aurora",
        "/opt/homebrew/bin/aurora",
        "/usr/local/bin/aurora",
    ]
    static var path: String? { paths.first { FileManager.default.isExecutableFile(atPath: $0) } }

    static func say(_ text: String) -> Bool {
        guard let path else { return false }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = ["say", text, "--visor", "--for", "1"]
        return (try? p.run()) != nil
    }
}

/// A small Liquid Glass badge that appears for a moment on the display the
/// pointer is on, then fades. Shows over full-screen apps and in every Space.
final class HUD {
    static let shared = HUD()
    private var panel: NSPanel?
    private var hideWork: DispatchWorkItem?
    private var levelBar: NSProgressIndicator?
    private var levelIcon: NSImageView?
    private var lastLevelDraw = 0.0

    /// "Scroll" / "Volume" / "Pointer" after a mode change.
    func show(scroll: Bool, place: HUDPlace) {
        let action = Prefs.shared.stickAction
        let icon = NSImageView(image: MenuIcon.image(on: scroll, action: action, ready: true))
        icon.contentTintColor = .labelColor
        let label = NSTextField(labelWithString: scroll ? action.modeName : "Pointer")
        label.font = .systemFont(ofSize: 14, weight: .semibold)
        levelBar = nil; levelIcon = nil
        present(NSStackView(views: [icon, label]), place: place)
    }

    /// A volume level bar while the stick changes the volume. Stays put while it
    /// updates, and fades once the changes stop.
    func showLevel(_ level: Float) {
        let now = CACurrentMediaTime()
        if let bar = levelBar, let icon = levelIcon, panel?.isVisible == true {
            if now - lastLevelDraw > 1.0 / 30 {
                lastLevelDraw = now
                bar.doubleValue = Double(level) * 100
                icon.image = speaker(level)
            }
            scheduleHide()
            return
        }
        lastLevelDraw = now
        let icon = NSImageView(image: speaker(level))
        icon.contentTintColor = .labelColor
        icon.widthAnchor.constraint(equalToConstant: 22).isActive = true
        let bar = NSProgressIndicator()
        bar.style = .bar
        bar.isIndeterminate = false
        bar.minValue = 0; bar.maxValue = 100
        bar.doubleValue = Double(level) * 100
        bar.widthAnchor.constraint(equalToConstant: 150).isActive = true
        levelBar = bar; levelIcon = icon
        present(NSStackView(views: [icon, bar]), place: Prefs.shared.hudPlace)
    }

    private func speaker(_ level: Float) -> NSImage {
        let name = level <= 0 ? "speaker.slash.fill" : level < 0.34 ? "speaker.wave.1.fill"
            : level < 0.67 ? "speaker.wave.2.fill" : "speaker.wave.3.fill"
        return NSImage(systemSymbolName: name, accessibilityDescription: "Volume")!
    }

    private func present(_ stack: NSStackView, place: HUDPlace) {
        guard let screen = Screens.underPointer() else { return }
        let panel = self.panel ?? makePanel()
        self.panel = panel
        stack.spacing = 8
        stack.alignment = .centerY
        stack.edgeInsets = NSEdgeInsets(top: 9, left: 14, bottom: 9, right: 16)
        let size = stack.fittingSize

        let glass = NSGlassEffectView(frame: NSRect(origin: .zero, size: size))
        glass.cornerRadius = size.height / 2
        stack.frame = glass.bounds
        stack.autoresizingMask = [.width, .height]
        glass.contentView = stack
        panel.contentView = glass
        panel.setContentSize(size)

        let mouse = NSEvent.mouseLocation, vf = screen.visibleFrame
        let wanted = place == .pointer
            ? NSPoint(x: mouse.x + 18, y: mouse.y - size.height - 18)
            : NSPoint(x: vf.midX - size.width / 2, y: vf.minY + 80)
        panel.setFrameOrigin(Screens.clamp(wanted, size: size, in: vf))
        panel.alphaValue = 1
        panel.orderFrontRegardless()
        scheduleHide()
    }

    private var generation = 0

    private func scheduleHide() {
        hideWork?.cancel()
        generation += 1
        let mine = generation
        panel?.alphaValue = 1
        let work = DispatchWorkItem { [weak self] in
            guard let panel = self?.panel else { return }
            NSAnimationContext.runAnimationGroup({ $0.duration = 0.25; panel.animator().alphaValue = 0 },
                                                 completionHandler: { [weak self] in
                // Shown again while fading? Then leave it up.
                guard let self, self.generation == mine else { return }
                panel.orderOut(nil)
                self.levelBar = nil; self.levelIcon = nil
            })
        }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8, execute: work)
    }

    private func makePanel() -> NSPanel {
        let p = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: true)
        p.level = .statusBar
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false   // the glass draws its own
        p.ignoresMouseEvents = true
        p.hidesOnDeactivate = false
        p.isReleasedWhenClosed = false
        p.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        return p
    }
}

/// The Mac's alert sounds, plus any the user added to ~/Library/Sounds.
enum Sounds {
    static let folders = ["/System/Library/Sounds", NSHomeDirectory() + "/Library/Sounds", "/Library/Sounds"]
    static let extensions: Set<String> = ["aiff", "aif", "caf", "wav", "m4a", "mp3"]

    static var all: [String: URL] {
        var found: [String: URL] = [:]
        for folder in folders {
            let urls = (try? FileManager.default.contentsOfDirectory(at: URL(fileURLWithPath: folder),
                                                                     includingPropertiesForKeys: nil)) ?? []
            for url in urls where extensions.contains(url.pathExtension.lowercased()) {
                let name = url.deletingPathExtension().lastPathComponent
                if found[name] == nil { found[name] = url }
            }
        }
        return found
    }
    static var names: [String] { all.keys.sorted { $0.localizedStandardCompare($1) == .orderedAscending } }

    private static var playing: NSSound?
    static func play(_ name: String, volume: Double) {
        guard let url = all[name], let sound = NSSound(contentsOf: url, byReference: true) else { return }
        playing?.stop()
        sound.volume = Float(volume)
        sound.play()
        playing = sound
    }
}

enum Feedback {
    static func modeChanged(scroll: Bool) {
        let prefs = Prefs.shared
        if prefs.sound { Sounds.play(scroll ? prefs.soundScroll : prefs.soundPointer, volume: prefs.soundVolume) }
        switch prefs.indicator {
        case .iconOnly: break
        case .hud: HUD.shared.show(scroll: scroll, place: prefs.hudPlace)
        case .aurora, .automatic:
            let text = !scroll ? "MOUSE" : prefs.stickAction == .volume ? "🔊 VOLUME" : "↕ SCROLL"
            if !Aurora.say(text) { HUD.shared.show(scroll: scroll, place: prefs.hudPlace) }
        }
    }
}
