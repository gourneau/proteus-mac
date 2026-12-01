// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 Joshua Gourneau
//
// Reads the Proteus, turns its stick into scrolling while scroll mode is on, and
// keeps its mode button from typing.
//
// Two standard permissions, no driver or system extension:
//   Input Monitoring  IOHIDManager reads the Proteus's own reports, which tells us
//                     which key presses and pointer motion came from the Proteus.
//   Accessibility     a CGEventTap drops those events, and we post scroll events.
//
// Scrolling is analog. The Proteus sends stick-as-mouse movement, where a bigger
// movement per report means the stick is pushed further. We normalise that to
// 0...1 "tilt" (learning the largest value we see), and a 120 Hz timer turns tilt
// into a smooth scroll speed: dead zone, then a response curve, then a boost that
// builds up while the stick is held at full tilt.

import AppKit
import IOKit.hid

let byowaveVendor = 0x366C
let proteusHIDProduct = 0x0006
private let ourMarker: Int64 = 0x5052_4F54 // tags events we post so our own tap lets them through
private let matchWindow = 0.1              // s: a key event this close to a Proteus press is the Proteus's
private let moveWindow = 0.05              // s: pointer motion this close to Proteus motion is the Proteus's
private let holdDelay = 0.012              // s: how long an unmatched key waits for a late Proteus report

final class Engine {
    static let shared = Engine()
    private let prefs = Prefs.shared
    private let live = Live.shared

    private var manager: IOHIDManager?
    private var tap: CFMachPort?
    private var devices = 0 { didSet { live.set(\.connected, devices > 0) } }

    /// Called on the main thread whenever scroll mode turns on or off.
    var onModeChange: ((Bool) -> Void)?
    var scrollMode = false {
        didSet {
            guard scrollMode != oldValue else { return }
            live.set(\.scrollMode, scrollMode)
            holdTime = 0; remX = 0; remY = 0; remV = 0
            updateTicker()
            onModeChange?(scrollMode)
        }
    }
    /// True while the settings window is open, so the live preview moves in pointer mode too.
    var previewing = false { didSet { updateTicker() } }

    // Mode button
    private var keyHeld = false, lastKeyPress = 0.0, lastKeyRelease = 0.0
    private var heldKeys: [CGEvent] = []

    // Stick
    private var rawX = 0.0, rawY = 0.0, lastX = 0.0, lastY = 0.0
    private var lastMove = 0.0, lastReport = 0.0, reportInterval = 0.02
    private var holdTime = 0.0, remX = 0.0, remY = 0.0, remV = 0.0, lastTick = 0.0, lastPublish = 0.0
    private var ticker: Timer?

    // MARK: Setup

    /// Check permissions and connect whatever we're now allowed to. Safe to call often.
    func refresh() {
        let inputOK = IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted
        let axOK = AXIsProcessTrusted()
        live.set(\.inputMonitoring, inputOK)
        live.set(\.accessibility, axOK)
        if manager == nil, inputOK { openHID() }
        if tap == nil, axOK { installTap() }
        if let tap, axOK, !CGEvent.tapIsEnabled(tap: tap) { CGEvent.tapEnable(tap: tap, enable: true) }
        live.set(\.hidOpen, manager != nil)
        live.set(\.tapOn, tap != nil && axOK)
    }

    private func openHID() {
        let m = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        IOHIDManagerSetDeviceMatching(m, [kIOHIDVendorIDKey: byowaveVendor,
                                          kIOHIDProductIDKey: proteusHIDProduct] as CFDictionary)
        let me = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterDeviceMatchingCallback(m, { ctx, _, _, _ in
            Unmanaged<Engine>.fromOpaque(ctx!).takeUnretainedValue().devices += 1
        }, me)
        IOHIDManagerRegisterDeviceRemovalCallback(m, { ctx, _, _, _ in
            let engine = Unmanaged<Engine>.fromOpaque(ctx!).takeUnretainedValue()
            engine.devices = max(0, engine.devices - 1)
        }, me)
        IOHIDManagerRegisterInputValueCallback(m, { ctx, _, _, value in
            Unmanaged<Engine>.fromOpaque(ctx!).takeUnretainedValue().hidValue(value)
        }, me)
        IOHIDManagerScheduleWithRunLoop(m, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
        if IOHIDManagerOpen(m, IOOptionBits(kIOHIDOptionsTypeNone)) == kIOReturnSuccess {
            manager = m
        } else {
            IOHIDManagerUnscheduleFromRunLoop(m, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
        }
    }

    private func installTap() {
        let types: [CGEventType] = [.keyDown, .keyUp, .mouseMoved,
                                    .leftMouseDragged, .rightMouseDragged, .otherMouseDragged]
        let mask = types.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
        guard let t = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                                        options: .defaultTap, eventsOfInterest: mask,
                                        callback: { _, type, event, ctx in
            Unmanaged<Engine>.fromOpaque(ctx!).takeUnretainedValue().filter(type, event)
        }, userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return }
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, t, 0), .commonModes)
        tap = t
    }

    // MARK: Proteus input (its own HID reports)

    private func hidValue(_ value: IOHIDValue) {
        let element = IOHIDValueGetElement(value)
        let page = IOHIDElementGetUsagePage(element), usage = IOHIDElementGetUsage(element)
        let v = IOHIDValueGetIntegerValue(value)
        let now = CACurrentMediaTime()

        if page == 0x07, usage == prefs.toggleKey.usage {
            if v != 0, !keyHeld {
                keyHeld = true; lastKeyPress = now
                if prefs.behavior == .hold { scrollMode = true } else { scrollMode.toggle() }
            } else if v == 0, keyHeld {
                keyHeld = false; lastKeyRelease = now
                if prefs.behavior == .hold { scrollMode = false }
            }
        } else if page == 0x01, usage == 0x30 || usage == 0x31 {   // X, Y movement
            let gap = now - lastReport
            if gap > 0.002 {
                if gap < 0.2 { reportInterval += (gap - reportInterval) * 0.2 }
                lastReport = now
            }
            let delta = Double(v)
            if usage == 0x30 { rawX = delta; lastX = now } else { rawY = delta; lastY = now }
            if v != 0 { lastMove = now }
            if abs(delta) > prefs.stickMax { prefs.stickMax = abs(delta) }   // learn full tilt
        }
    }

    // MARK: Scrolling

    private func updateTicker() {
        if scrollMode || previewing {
            guard ticker == nil else { return }
            lastTick = CACurrentMediaTime()
            let t = Timer(timeInterval: 1.0 / 120, repeats: true) { [weak self] _ in self?.tick() }
            RunLoop.main.add(t, forMode: .common)
            ticker = t
        } else {
            ticker?.invalidate(); ticker = nil
            live.set(\.stick, .zero); live.set(\.speed, 0); live.set(\.boost, 1)
        }
    }

    private func tick() {
        let now = CACurrentMediaTime()
        let dt = min(0.05, now - lastTick)
        lastTick = now

        // The stick is "released" once reports stop arriving.
        let stale = max(0.035, reportInterval * 2.5)
        let full = max(1, prefs.stickMax)
        var nx = (now - lastX < stale ? rawX : 0) / full
        var ny = (now - lastY < stale ? rawY : 0) / full
        let tilt = (nx * nx + ny * ny).squareRoot()
        if tilt > 1 { nx /= tilt; ny /= tilt }

        var speed = 0.0, boost = 1.0
        let dz = min(prefs.deadZone, 0.9)
        if tilt > dz {
            let t = (min(tilt, 1) - dz) / (1 - dz)
            if prefs.boost, tilt >= prefs.boostThreshold { holdTime += dt } else { holdTime = max(0, holdTime - dt * 4) }
            if prefs.boost {
                let r = min(1, holdTime / max(0.1, prefs.boostRamp))
                boost = 1 + (prefs.maxBoost - 1) * r * r * (3 - 2 * r)   // smoothstep
            }
            speed = pow(t, prefs.curve) * prefs.topSpeed * boost

            if prefs.stickAction == .volume {
                // Up for louder, down for quieter; the further you push, the faster.
                let rate = pow(t, prefs.curve) * prefs.volumeRate / 100 * boost   // fraction per second
                speed = rate * 100
                if scrollMode, abs(ny) >= abs(nx) {
                    let change = (ny < 0 ? 1 : -1) * (prefs.reverse ? -1 : 1) * rate * dt
                    if let level = SystemVolume.get(), SystemVolume.set(level + Float(change)) {
                        HUD.shared.showLevel(SystemVolume.get() ?? level)
                    } else {
                        remV += change * 64   // fall back to 1/64 volume key steps
                        while abs(remV) >= 1 {
                            Media.volumeStep(up: remV > 0)
                            remV -= remV > 0 ? 1 : -1
                        }
                    }
                }
                publishPreview(now, nx, ny, speed, boost)
                return
            }

            var ux = prefs.horizontal ? nx : 0, uy = ny
            if prefs.horizontal, prefs.axisLock { if abs(uy) >= abs(ux) { ux = 0 } else { uy = 0 } }
            let len = (ux * ux + uy * uy).squareRoot()
            if scrollMode, len > 0 {
                // Stick direction is the direction you travel through the page.
                let sign = prefs.reverse ? 1.0 : -1.0
                remX += sign * ux / len * speed * dt
                remY += sign * uy / len * speed * dt
                postScroll()
            }
        } else {
            holdTime = 0
        }

        publishPreview(now, nx, ny, speed, boost)
    }

    private func publishPreview(_ now: Double, _ nx: Double, _ ny: Double, _ speed: Double, _ boost: Double) {
        guard previewing, now - lastPublish > 1.0 / 30 else { return }
        lastPublish = now
        live.set(\.stick, CGPoint(x: nx, y: ny)); live.set(\.speed, speed); live.set(\.boost, boost)
    }

    private func postScroll() {
        let wx = Int32(remX.rounded(.towardZero)), wy = Int32(remY.rounded(.towardZero))
        guard wx != 0 || wy != 0 else { return }
        remX -= Double(wx); remY -= Double(wy)
        guard let e = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2,
                              wheel1: wy, wheel2: wx, wheel3: 0) else { return }
        // Aim at the window under the pointer, on whichever display that is.
        if let here = CGEvent(source: nil)?.location { e.location = here }
        e.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
        e.setIntegerValueField(.eventSourceUserData, value: ourMarker)
        e.post(tap: .cghidEventTap)
    }

    // MARK: Event filter (everything the system delivers)

    private func filter(_ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
        let pass = Unmanaged.passUnretained(event)
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return pass
        }
        if event.getIntegerValueField(.eventSourceUserData) == ourMarker { return pass }
        let now = CACurrentMediaTime()

        switch type {
        case .keyDown, .keyUp:
            guard event.getIntegerValueField(.keyboardEventKeycode) == prefs.toggleKey.keyCode,
                  devices > 0, manager != nil else { return pass }
            if isProteusKey(type, now) { return nil }
            // The system's copy of a key can arrive a moment before the Proteus's own report.
            // Hold it briefly: if the report shows up it was the Proteus, otherwise replay it.
            if let copy = event.copy() {
                heldKeys.append(copy)
                if heldKeys.count == 1 {
                    DispatchQueue.main.asyncAfter(deadline: .now() + holdDelay) { [weak self] in self?.replayHeldKeys() }
                }
            }
            return nil
        default:   // pointer motion: in scroll mode, drop the Proteus's
            return scrollMode && now - lastMove < moveWindow ? nil : pass
        }
    }

    private func isProteusKey(_ type: CGEventType, _ now: Double) -> Bool {
        keyHeld || now - lastKeyPress < matchWindow || (type == .keyUp && now - lastKeyRelease < matchWindow)
    }

    private func replayHeldKeys() {
        let now = CACurrentMediaTime()
        for e in heldKeys where !isProteusKey(e.type, now) {
            e.setIntegerValueField(.eventSourceUserData, value: ourMarker)
            e.post(tap: .cghidEventTap)
        }
        heldKeys.removeAll()
    }
}
