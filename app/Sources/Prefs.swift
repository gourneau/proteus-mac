// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 Joshua Gourneau
//
// Settings (saved in UserDefaults) and live state shown in the windows.

import Foundation
import CoreGraphics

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

enum HUDPlace: String, CaseIterable {
    case pointer, bottom
}

final class Prefs: ObservableObject {
    static let shared = Prefs()
    static let modeButtonID = UUID()   // identifies the mode button's Detect control
    private let d = UserDefaults.standard

    static let factory: [String: Any] = [
        "triggerPage": 0x07,     // the mode button: Backspace until Detect picks another
        "triggerUsage": 0x2A,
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
        "volumeRate": 40.0,      // percent of the range per second at full tilt
        "sound": false,          // off by default
        "soundVolume": 0.5,
    ]

    @Published var trigger: Trigger {
        didSet { d.set(Int(trigger.page), forKey: "triggerPage"); d.set(Int(trigger.usage), forKey: "triggerUsage") }
    }
    /// Button remaps. Kept by "Restore defaults".
    @Published var remaps: [Remap] {
        didSet { if let data = try? JSONEncoder().encode(remaps) { d.set(data, forKey: "remaps") } }
    }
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
    /// The layers, in the order the mode button cycles through them.
    @Published var layers: [Layer] {
        didSet { if let data = try? JSONEncoder().encode(layers) { d.set(data, forKey: "layers") } }
    }
    @Published var volumeRate: Double { didSet { d.set(volumeRate, forKey: "volumeRate") } }
    @Published var sound: Bool { didSet { d.set(sound, forKey: "sound") } }
    @Published var soundVolume: Double { didSet { d.set(soundVolume, forKey: "soundVolume") } }

    private init() {
        d.register(defaults: Self.factory)
        trigger = .backspace; remaps = []; behavior = .toggle; indicator = .automatic; hudPlace = .pointer
        topSpeed = 0; curve = 0; deadZone = 0; horizontal = false; axisLock = false; reverse = false
        boost = false; boostThreshold = 0; boostRamp = 0; maxBoost = 0; stickMax = 0; sound = false
        soundVolume = 0; volumeRate = 0; layers = []
        load()
    }

    private func load() {
        // Settings from 1.2 and earlier named the mode key; carry it over once.
        let oldKeys: [String: Int] = ["forwardDelete": 0x4C, "f13": 0x68, "f14": 0x69, "f15": 0x6A,
                                      "f16": 0x6B, "f17": 0x6C, "f18": 0x6D, "f19": 0x6E]
        if let old = d.string(forKey: "toggleKey") {
            if let usage = oldKeys[old] { d.set(0x07, forKey: "triggerPage"); d.set(usage, forKey: "triggerUsage") }
            d.removeObject(forKey: "toggleKey")
        }
        trigger = Trigger(page: UInt32(d.integer(forKey: "triggerPage")), usage: UInt32(d.integer(forKey: "triggerUsage")))
        remaps = d.data(forKey: "remaps").flatMap { try? JSONDecoder().decode([Remap].self, from: $0) } ?? []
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
        volumeRate = d.double(forKey: "volumeRate")
        sound = d.bool(forKey: "sound")
        if let data = d.data(forKey: "layers"), let saved = try? JSONDecoder().decode([Layer].self, from: data), !saved.isEmpty {
            layers = saved
        } else {
            // First run, or settings from 1.3 and earlier: Pointer, then the one mode they had.
            let old = d.string(forKey: "stickAction") == "volume" ? StickAction.volume : .scroll
            layers = [Layer(name: "Pointer", stick: .pointer, sound: d.string(forKey: "soundPointer") ?? "Pop"),
                      Layer(name: old == .volume ? "Volume" : "Scroll", stick: old,
                            sound: d.string(forKey: "soundScroll") ?? "Tink")]
        }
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
    @Published var layerIndex = 0
    @Published var action = StickAction.pointer   // what the stick does in the current layer
    @Published var layerName = "Pointer"
    @Published var connected = false
    @Published var inputMonitoring = false
    @Published var accessibility = false
    @Published var hidOpen = false
    @Published var heardInput = false       // the controller (not just the dongle) has sent something
    @Published var karabinerRunning = false
    @Published var tapOn = false
    @Published var learning: UUID?       // which Detect button is waiting for a press
    @Published var stick = CGPoint.zero   // -1...1 on each axis, y down
    @Published var speed = 0.0           // pixels per second
    @Published var boost = 1.0

    var ready: Bool { hidOpen && tapOn }

    /// Assign only when different, so SwiftUI and the menu bar don't redraw for nothing.
    func set<T: Equatable>(_ path: ReferenceWritableKeyPath<Live, T>, _ value: T) {
        if self[keyPath: path] != value { self[keyPath: path] = value }
    }
}
