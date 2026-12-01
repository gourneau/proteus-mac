// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 Joshua Gourneau
//
// Settings (saved in UserDefaults) and live state shown in the windows.

import Foundation
import CoreGraphics

/// Keys the Proteus can send for the mode button. `usage` is the HID keyboard
/// usage the Proteus reports; `keyCode` is the macOS key code the system delivers.
enum ToggleKey: String, CaseIterable, Identifiable {
    case backspace, forwardDelete, f13, f14, f15, f16, f17, f18, f19
    var id: String { rawValue }
    var title: String {
        switch self {
        case .backspace: "Backspace"
        case .forwardDelete: "Forward Delete"
        default: rawValue.uppercased()
        }
    }
    var usage: UInt32 {
        switch self {
        case .backspace: 0x2A
        case .forwardDelete: 0x4C
        case .f13: 0x68
        case .f14: 0x69
        case .f15: 0x6A
        case .f16: 0x6B
        case .f17: 0x6C
        case .f18: 0x6D
        case .f19: 0x6E
        }
    }
    var keyCode: Int64 {
        switch self {
        case .backspace: 51
        case .forwardDelete: 117
        case .f13: 105
        case .f14: 107
        case .f15: 113
        case .f16: 106
        case .f17: 64
        case .f18: 79
        case .f19: 80
        }
    }
}

enum ButtonBehavior: String, CaseIterable {
    case toggle, hold
}

/// How a mode change is shown, besides the menu bar icon (which always changes).
enum Indicator: String, CaseIterable, Identifiable {
    case automatic, aurora, hud, iconOnly
    var id: String { rawValue }
    var title: String {
        switch self {
        case .automatic: "Automatic (Aurora Glass if installed)"
        case .aurora: "Aurora Glass"
        case .hud: "Pop-up badge"
        case .iconOnly: "Menu bar icon only"
        }
    }
}

/// What the stick does while the mode is on.
enum StickAction: String, CaseIterable, Identifiable {
    case scroll, volume
    var id: String { rawValue }
    var title: String { self == .scroll ? "Scrolling" : "System volume" }
    var modeName: String { self == .scroll ? "Scroll" : "Volume" }
}

enum HUDPlace: String, CaseIterable {
    case pointer, bottom
}

final class Prefs: ObservableObject {
    static let shared = Prefs()
    private let d = UserDefaults.standard

    static let factory: [String: Any] = [
        "toggleKey": ToggleKey.backspace.rawValue,
        "behavior": ButtonBehavior.toggle.rawValue,
        "topSpeed": 1500.0,      // pixels per second at full tilt, before boost
        "curve": 1.8,            // 1 = linear; higher = finer control near the center
        "deadZone": 0.08,        // fraction of full tilt that does nothing
        "horizontal": true,
        "axisLock": true,        // scroll along one axis at a time
        "reverse": false,
        "boost": true,
        "boostThreshold": 0.85,  // fraction of full tilt that counts as "full"
        "boostRamp": 1.5,        // seconds held at full tilt to reach max boost
        "maxBoost": 4.0,
        "stickMax": 8.0,         // largest per-report movement seen; learned automatically
        "indicator": Indicator.automatic.rawValue,
        "hudPlace": HUDPlace.pointer.rawValue,
        "stickAction": StickAction.scroll.rawValue,
        "volumeRate": 40.0,      // percent of the range per second at full tilt
        "sound": false,          // off by default
        "soundScroll": "Tink",
        "soundPointer": "Pop",
        "soundVolume": 0.5,
    ]

    @Published var toggleKey: ToggleKey { didSet { d.set(toggleKey.rawValue, forKey: "toggleKey") } }
    @Published var behavior: ButtonBehavior { didSet { d.set(behavior.rawValue, forKey: "behavior") } }
    @Published var topSpeed: Double { didSet { d.set(topSpeed, forKey: "topSpeed") } }
    @Published var curve: Double { didSet { d.set(curve, forKey: "curve") } }
    @Published var deadZone: Double { didSet { d.set(deadZone, forKey: "deadZone") } }
    @Published var horizontal: Bool { didSet { d.set(horizontal, forKey: "horizontal") } }
    @Published var axisLock: Bool { didSet { d.set(axisLock, forKey: "axisLock") } }
    @Published var reverse: Bool { didSet { d.set(reverse, forKey: "reverse") } }
    @Published var boost: Bool { didSet { d.set(boost, forKey: "boost") } }
    @Published var boostThreshold: Double { didSet { d.set(boostThreshold, forKey: "boostThreshold") } }
    @Published var boostRamp: Double { didSet { d.set(boostRamp, forKey: "boostRamp") } }
    @Published var maxBoost: Double { didSet { d.set(maxBoost, forKey: "maxBoost") } }
    @Published var stickMax: Double { didSet { d.set(stickMax, forKey: "stickMax") } }
    @Published var indicator: Indicator { didSet { d.set(indicator.rawValue, forKey: "indicator") } }
    @Published var hudPlace: HUDPlace { didSet { d.set(hudPlace.rawValue, forKey: "hudPlace") } }
    @Published var stickAction: StickAction { didSet { d.set(stickAction.rawValue, forKey: "stickAction") } }
    @Published var volumeRate: Double { didSet { d.set(volumeRate, forKey: "volumeRate") } }
    @Published var sound: Bool { didSet { d.set(sound, forKey: "sound") } }
    @Published var soundScroll: String { didSet { d.set(soundScroll, forKey: "soundScroll") } }
    @Published var soundPointer: String { didSet { d.set(soundPointer, forKey: "soundPointer") } }
    @Published var soundVolume: Double { didSet { d.set(soundVolume, forKey: "soundVolume") } }

    private init() {
        d.register(defaults: Self.factory)
        toggleKey = .backspace; behavior = .toggle; indicator = .automatic; hudPlace = .pointer
        topSpeed = 0; curve = 0; deadZone = 0; horizontal = false; axisLock = false; reverse = false
        boost = false; boostThreshold = 0; boostRamp = 0; maxBoost = 0; stickMax = 0; sound = false
        soundScroll = ""; soundPointer = ""; soundVolume = 0; stickAction = .scroll; volumeRate = 0
        load()
    }

    private func load() {
        toggleKey = ToggleKey(rawValue: d.string(forKey: "toggleKey") ?? "") ?? .backspace
        behavior = ButtonBehavior(rawValue: d.string(forKey: "behavior") ?? "") ?? .toggle
        indicator = Indicator(rawValue: d.string(forKey: "indicator") ?? "") ?? .automatic
        hudPlace = HUDPlace(rawValue: d.string(forKey: "hudPlace") ?? "") ?? .pointer
        topSpeed = d.double(forKey: "topSpeed")
        curve = d.double(forKey: "curve")
        deadZone = d.double(forKey: "deadZone")
        horizontal = d.bool(forKey: "horizontal")
        axisLock = d.bool(forKey: "axisLock")
        reverse = d.bool(forKey: "reverse")
        boost = d.bool(forKey: "boost")
        boostThreshold = d.double(forKey: "boostThreshold")
        boostRamp = d.double(forKey: "boostRamp")
        maxBoost = d.double(forKey: "maxBoost")
        stickMax = d.double(forKey: "stickMax")
        stickAction = StickAction(rawValue: d.string(forKey: "stickAction") ?? "") ?? .scroll
        volumeRate = d.double(forKey: "volumeRate")
        sound = d.bool(forKey: "sound")
        soundScroll = d.string(forKey: "soundScroll") ?? "Tink"
        soundPointer = d.string(forKey: "soundPointer") ?? "Pop"
        soundVolume = d.double(forKey: "soundVolume")
    }

    /// Restore everything except the learned stick range.
    func reset() {
        for key in Self.factory.keys where key != "stickMax" { d.removeObject(forKey: key) }
        load()
    }
}

/// What the app is doing right now, for the menu bar icon and the windows.
final class Live: ObservableObject {
    static let shared = Live()
    @Published var scrollMode = false
    @Published var connected = false
    @Published var inputMonitoring = false
    @Published var accessibility = false
    @Published var hidOpen = false
    @Published var tapOn = false
    @Published var stick = CGPoint.zero   // -1...1 on each axis, y down
    @Published var speed = 0.0           // pixels per second
    @Published var boost = 1.0

    var ready: Bool { hidOpen && tapOn }

    /// Assign only when different, so SwiftUI and the menu bar don't redraw for nothing.
    func set<T: Equatable>(_ path: ReferenceWritableKeyPath<Live, T>, _ value: T) {
        if self[keyPath: path] != value { self[keyPath: path] = value }
    }
}
