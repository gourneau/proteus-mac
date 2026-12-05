// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 Joshua Gourneau
//
// Other gamepads, as an extra: Xbox, PlayStation, Switch Pro and the other controllers
// macOS supports itself, read through Apple's GameController framework (USB or
// Bluetooth). Each one's input becomes a GIPState, the same thing the Proteus's
// controller (Xbox) mode produces, so layers, remaps and the mode button work the
// same way, with the same defaults (left stick click switches layers, A and B click).
//
// The Proteus doesn't come through here. macOS has no driver for it in controller
// mode, so GIPController.swift reads it directly, and in HID mode it's a keyboard and
// mouse. Nothing in this file changes how the Proteus works.
//
// On by default. There's no setting in the app; to turn it off:
//   defaults write com.gourneau.ProteusMac otherGamepads -bool false

import Foundation
import GameController

final class Gamepads {
    /// New input from a gamepad (by an id of our own). Only sent when something changed.
    var onState: ((UInt64, GIPState) -> Void)?
    /// A gamepad connected or its battery changed; nil when it went away.
    var onStatus: ((UInt64, GIPStatus?) -> Void)?
    var log: ((String) -> Void)?

    static var enabled: Bool { UserDefaults.standard.object(forKey: "otherGamepads") as? Bool ?? true }

    private var ids: [ObjectIdentifier: UInt64] = [:]
    private var states: [UInt64: GIPState] = [:]
    private var statuses: [UInt64: GIPStatus] = [:]
    private var nextID: UInt64 = 1 << 62   // well apart from the dongles' registry entry ids
    private var observers: [NSObjectProtocol] = []

    func start() {
        guard Self.enabled, observers.isEmpty else { return }
        GCController.shouldMonitorBackgroundEvents = true   // a menu bar app is never frontmost
        let nc = NotificationCenter.default
        observers.append(nc.addObserver(forName: .GCControllerDidConnect, object: nil, queue: .main) { [weak self] n in
            if let c = n.object as? GCController { self?.connected(c) }
        })
        observers.append(nc.addObserver(forName: .GCControllerDidDisconnect, object: nil, queue: .main) { [weak self] n in
            if let c = n.object as? GCController { self?.disconnected(c) }
        })
        GCController.controllers().forEach(connected)
    }

    /// Let go of every gamepad (on quit), releasing anything they held.
    func stop() {
        observers.forEach(NotificationCenter.default.removeObserver)
        observers.removeAll()
        GCController.controllers().forEach(disconnected)
    }

    private func connected(_ c: GCController) {
        let key = ObjectIdentifier(c)
        guard ids[key] == nil, let pad = c.extendedGamepad else { return }   // full-size gamepads only
        let name = c.vendorName ?? "Gamepad"
        if name.localizedCaseInsensitiveContains("byowave") { return }   // the Proteus has its own path
        let id = nextID
        nextID += 1
        ids[key] = id
        log?("\(name) connected (\(c.productCategory))")
        pad.valueChangedHandler = { [weak self, weak c] pad, _ in
            guard let self, let c else { return }
            self.input(id, c, pad)
        }
        input(id, c, pad)   // its resting state, and its status
    }

    private func disconnected(_ c: GCController) {
        guard let id = ids.removeValue(forKey: ObjectIdentifier(c)) else { return }
        c.extendedGamepad?.valueChangedHandler = nil
        states[id] = nil
        statuses[id] = nil
        log?("\(c.vendorName ?? "Gamepad") disconnected")
        onStatus?(id, nil)
    }

    private func input(_ id: UInt64, _ c: GCController, _ pad: GCExtendedGamepad) {
        let status = Self.status(c)
        if statuses[id] != status { statuses[id] = status; onStatus?(id, status) }
        let state = Self.state(pad, previous: states[id] ?? GIPState())
        if states[id] != state { states[id] = state; onState?(id, state) }
    }

    private static func status(_ c: GCController) -> GIPStatus {
        var s = GIPStatus(open: true, linked: true)
        if let b = c.battery, b.batteryState != .unknown {
            s.batteryType = 2
            s.batteryLevel = min(3, Int(b.batteryLevel * 4))   // 0 low ... 3 full, as GIP reports it
        }
        return s
    }

    /// The gamepad in the Xbox layout. On a PlayStation controller Cross is A, Circle B,
    /// Square X, Triangle Y, Create View and Options Menu.
    static func state(_ p: GCExtendedGamepad, previous: GIPState) -> GIPState {
        var s = GIPState()
        let buttons: [(GCControllerButtonInput?, GIPButton)] = [
            (p.buttonA, .a), (p.buttonB, .b), (p.buttonX, .x), (p.buttonY, .y),
            (p.leftShoulder, .lb), (p.rightShoulder, .rb),
            (p.buttonOptions, .view), (p.buttonMenu, .menu), (p.buttonHome, .guide),
            (p.leftThumbstickButton, .l3), (p.rightThumbstickButton, .r3),
            (p.dpad.up, .dpadUp), (p.dpad.down, .dpadDown), (p.dpad.left, .dpadLeft), (p.dpad.right, .dpadRight),
        ]
        for (button, gip) in buttons where button?.isPressed == true { s.set(gip, true) }
        if let xbox = p as? GCXboxGamepad, xbox.buttonShare?.isPressed == true { s.set(.share, true) }

        let axis = { (v: Float) in Int16(clamping: Int((max(-1, min(1, v)) * 32767).rounded())) }
        s.leftX = axis(p.leftThumbstick.xAxis.value); s.leftY = axis(p.leftThumbstick.yAxis.value)   // up is positive, as in GIP
        s.rightX = axis(p.rightThumbstick.xAxis.value); s.rightY = axis(p.rightThumbstick.yAxis.value)
        s.leftTrigger = UInt16(max(0, min(1, p.leftTrigger.value)) * 1023)
        s.rightTrigger = UInt16(max(0, min(1, p.rightTrigger.value)) * 1023)
        // Triggers as buttons, with the same hysteresis as the Proteus (GIPSession.parseInput).
        for (value, button) in [(s.leftTrigger, GIPButton.lt), (s.rightTrigger, .rt)] {
            s.set(button, previous.pressed(button) ? value >= 256 : value >= 384)
        }
        return s
    }
}
