// Proteus Scroll: a menu bar app that turns the Byowave Proteus's stick into a
// scroll wheel while scroll mode is on. Backspace from the Proteus toggles it.
//
// No driver or system extension. It needs two standard permissions:
//   Input Monitoring  to read the Proteus's own HID reports (IOHIDManager), so it
//                     knows which key presses and movement came from the Proteus
//   Accessibility     to filter events (CGEventTap) and post scroll events
//
// Everything else passes through untouched: your keyboard's Backspace still
// deletes, and your trackpad still moves the pointer.

import AppKit
import IOKit.hid
import ServiceManagement

let byowaveVendor = 0x366C
let proteusHIDProduct = 0x0006
let toggleUsage: UInt32 = 0x2A     // Backspace, HID keyboard page 0x07
let toggleKeyCode: Int64 = 51      // Backspace as a macOS key code
let ourMarker: Int64 = 0x5052_4F54 // tags events we post so our tap lets them through
let matchWindow = 0.1              // seconds: a key event this close to a Proteus press is the Proteus's
let moveWindow = 0.05              // seconds: pointer motion this close to Proteus motion is the Proteus's
let holdDelay = 0.012              // seconds: how long an unmatched Backspace waits for a late Proteus report

let auroraPaths = [
    "/Applications/AuroraGlass.app/Contents/MacOS/aurora",
    NSHomeDirectory() + "/.local/bin/aurora",
    "/opt/homebrew/bin/aurora",
    "/usr/local/bin/aurora",
]

final class ProteusScroll: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    let defaults = UserDefaults.standard
    var manager: IOHIDManager?
    var tap: CFMachPort?
    var connected = 0
    var retryTimer: Timer?

    var scrollMode = false { didSet { if scrollMode != oldValue { modeChanged() } } }
    var keyHeld = false
    var lastKeyPress = 0.0, lastKeyRelease = 0.0, lastMove = 0.0
    var heldKeys: [CGEvent] = []

    var speed: Double { defaults.object(forKey: "speed") as? Double ?? 4 }
    var reverse: Bool { defaults.bool(forKey: "reverse") }
    var useAurora: Bool { defaults.object(forKey: "aurora") as? Bool ?? true }
    var auroraPath: String? { auroraPaths.first { FileManager.default.isExecutableFile(atPath: $0) } }

    // MARK: Startup

    func applicationDidFinishLaunching(_ note: Notification) {
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        updateIcon()
        IOHIDRequestAccess(kIOHIDRequestTypeListenEvent)
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        setUp()
        // Permissions are granted in System Settings while we run; keep trying until both work.
        retryTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in self?.setUp() }
    }

    func setUp() {
        if manager == nil { openHID() }
        if tap == nil { installTap() }
        if manager != nil && tap != nil { retryTimer?.invalidate(); retryTimer = nil }
        updateIcon()
    }

    func openHID() {
        guard IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted else { return }
        let m = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        IOHIDManagerSetDeviceMatching(m, [kIOHIDVendorIDKey: byowaveVendor,
                                          kIOHIDProductIDKey: proteusHIDProduct] as CFDictionary)
        let ctx = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterDeviceMatchingCallback(m, { ctx, _, _, _ in
            let me = Unmanaged<ProteusScroll>.fromOpaque(ctx!).takeUnretainedValue()
            me.connected += 1; me.updateIcon()
        }, ctx)
        IOHIDManagerRegisterDeviceRemovalCallback(m, { ctx, _, _, _ in
            let me = Unmanaged<ProteusScroll>.fromOpaque(ctx!).takeUnretainedValue()
            me.connected = max(0, me.connected - 1); me.updateIcon()
        }, ctx)
        IOHIDManagerRegisterInputValueCallback(m, { ctx, _, _, value in
            Unmanaged<ProteusScroll>.fromOpaque(ctx!).takeUnretainedValue().hidValue(value)
        }, ctx)
        IOHIDManagerScheduleWithRunLoop(m, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
        guard IOHIDManagerOpen(m, IOOptionBits(kIOHIDOptionsTypeNone)) == kIOReturnSuccess else { return }
        manager = m
    }

    func installTap() {
        guard AXIsProcessTrusted() else { return }
        let types: [CGEventType] = [.keyDown, .keyUp, .mouseMoved,
                                    .leftMouseDragged, .rightMouseDragged, .otherMouseDragged]
        let mask = types.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
        guard let t = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                                        options: .defaultTap, eventsOfInterest: mask,
                                        callback: { _, type, event, ctx in
            Unmanaged<ProteusScroll>.fromOpaque(ctx!).takeUnretainedValue().filter(type, event)
        }, userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return }
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, t, 0), .commonModes)
        tap = t
    }

    // MARK: Proteus input (from its own HID reports)

    func hidValue(_ value: IOHIDValue) {
        let element = IOHIDValueGetElement(value)
        let page = IOHIDElementGetUsagePage(element), usage = IOHIDElementGetUsage(element)
        let v = IOHIDValueGetIntegerValue(value)
        let now = CACurrentMediaTime()
        switch (page, usage) {
        case (0x07, toggleUsage):
            if v != 0, !keyHeld { keyHeld = true; lastKeyPress = now; scrollMode.toggle() }
            if v == 0, keyHeld { keyHeld = false; lastKeyRelease = now }
        case (0x01, 0x30), (0x01, 0x31):   // X, Y movement
            guard v != 0 else { return }
            lastMove = now
            if scrollMode { scroll(vertical: usage == 0x31, by: v) }
        default:
            break
        }
    }

    // Stick direction is the direction you travel through the page.
    func scroll(vertical: Bool, by delta: Int) {
        let amount = Int32((-Double(delta) * speed * (reverse ? -1 : 1)).rounded())
        guard amount != 0, let e = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2,
                                           wheel1: vertical ? amount : 0,
                                           wheel2: vertical ? 0 : amount, wheel3: 0) else { return }
        e.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
        e.setIntegerValueField(.eventSourceUserData, value: ourMarker)
        e.post(tap: .cghidEventTap)
    }

    // MARK: Event filter (everything the system delivers)

    func filter(_ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
        let pass = Unmanaged.passUnretained(event)
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return pass
        }
        if event.getIntegerValueField(.eventSourceUserData) == ourMarker { return pass }
        let now = CACurrentMediaTime()
        switch type {
        case .keyDown, .keyUp:
            guard event.getIntegerValueField(.keyboardEventKeycode) == toggleKeyCode, connected > 0
            else { return pass }
            if isProteusKey(type, now) { return nil }
            // The system's copy of a key can arrive a moment before the Proteus's report.
            // Hold it briefly; if the report shows up, it was the Proteus, otherwise replay it.
            if let copy = event.copy() {
                heldKeys.append(copy)
                if heldKeys.count == 1 {
                    DispatchQueue.main.asyncAfter(deadline: .now() + holdDelay) { [weak self] in self?.releaseHeldKeys() }
                }
            }
            return nil
        default:   // pointer motion
            return scrollMode && now - lastMove < moveWindow ? nil : pass
        }
    }

    func isProteusKey(_ type: CGEventType, _ now: Double) -> Bool {
        keyHeld || now - lastKeyPress < matchWindow || (type == .keyUp && now - lastKeyRelease < matchWindow)
    }

    func releaseHeldKeys() {
        let now = CACurrentMediaTime()
        for e in heldKeys where !isProteusKey(e.type, now) {
            e.setIntegerValueField(.eventSourceUserData, value: ourMarker)
            e.post(tap: .cghidEventTap)
        }
        heldKeys.removeAll()
    }

    // MARK: Feedback

    func modeChanged() {
        updateIcon()
        guard useAurora, let path = auroraPath else { return }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = ["say", scrollMode ? "↕ SCROLL" : "MOUSE", "--visor", "--for", "1"]
        try? p.run()
    }

    func updateIcon() {
        guard let button = statusItem.button else { return }
        let name = scrollMode ? "arrow.up.and.down" : "computermouse"
        button.image = NSImage(systemSymbolName: name, accessibilityDescription: scrollMode ? "Scroll mode" : "Pointer mode")
        button.appearsDisabled = connected == 0 || manager == nil || tap == nil
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let status = manager == nil || tap == nil ? "Needs permission (see below)"
            : connected > 0 ? "Proteus connected" : "Proteus not found (HID mode?)"
        menu.addItem(withTitle: status, action: nil, keyEquivalent: "")
        add(menu, "Scroll mode", #selector(toggleMode), on: scrollMode)
        menu.addItem(.separator())

        let speeds = NSMenu()
        for (title, value) in [("Slow", 2.0), ("Normal", 4.0), ("Fast", 8.0), ("Very fast", 16.0)] {
            let item = add(speeds, title, #selector(setSpeed(_:)), on: speed == value)
            item.representedObject = value
        }
        menu.addItem(withTitle: "Scroll speed", action: nil, keyEquivalent: "").submenu = speeds
        add(menu, "Reverse scroll direction", #selector(toggleReverse), on: reverse)
        if auroraPath != nil { add(menu, "Flash mode in Aurora Glass", #selector(toggleAurora), on: useAurora) }
        menu.addItem(.separator())

        if IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) != kIOHIDAccessTypeGranted {
            add(menu, "Allow Input Monitoring…", #selector(openInputMonitoring))
        }
        if !AXIsProcessTrusted() { add(menu, "Allow Accessibility…", #selector(openAccessibility)) }
        add(menu, "Open at login", #selector(toggleLogin), on: SMAppService.mainApp.status == .enabled)
        add(menu, "Quit Proteus Scroll", #selector(NSApplication.terminate(_:)))
    }

    @discardableResult
    func add(_ menu: NSMenu, _ title: String, _ action: Selector, on: Bool = false) -> NSMenuItem {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
        item.target = action == #selector(NSApplication.terminate(_:)) ? NSApp : self
        item.state = on ? .on : .off
        return item
    }

    @objc func toggleMode() { scrollMode.toggle() }
    @objc func setSpeed(_ item: NSMenuItem) { defaults.set(item.representedObject as? Double, forKey: "speed") }
    @objc func toggleReverse() { defaults.set(!reverse, forKey: "reverse") }
    @objc func toggleAurora() { defaults.set(!useAurora, forKey: "aurora") }
    @objc func openInputMonitoring() { openSettings("Privacy_ListenEvent") }
    @objc func openAccessibility() { openSettings("Privacy_Accessibility") }
    @objc func toggleLogin() {
        let service = SMAppService.mainApp
        if service.status == .enabled { try? service.unregister() } else { try? service.register() }
    }

    func openSettings(_ pane: String) {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)")!)
    }
}

let app = NSApplication.shared
let delegate = ProteusScroll()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
