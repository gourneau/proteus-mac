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

/// Other gamepads (Xbox, PlayStation, Switch Pro...): ask the first time one connects, or not.
enum GamepadUse: String {
    case ask, on, off
}

/// Units for Stats distances.
enum StatsUnits: String, CaseIterable, Identifiable {
    case automatic, metric, us
    var id: String { rawValue }
    var title: String {
        switch self {
        case .automatic: "Automatic"
        case .metric: "Metric"
        case .us: "US"
        }
    }
}

enum HUDPlace: String, CaseIterable {
    case pointer, bottom
}

final class Prefs: ObservableObject {
    static let shared = Prefs()
    static let modeButtonID = UUID()   // identifies the mode button's Detect control
    static let gipModeButtonID = UUID()   // ...and the controller-mode one's
    private let d = UserDefaults.standard

    static let factory: [String: Any] = [
        "triggerPage": 0x07,     // the mode button: Backspace until Detect picks another
        "triggerUsage": 0x08,    // E: what pressing the stick in sends by default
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
        "indicator": Indicator.iconOnly.rawValue,
        "hudPlace": HUDPlace.pointer.rawValue,
        "volumeRate": 40.0,      // percent of the range per second at full tilt
        "linkLayers": false,     // each controller has its own layer; true: switching one switches all
        "blockUnmapped": true,   // swallow Proteus keys that aren't remapped (no stray typing or beeps)
        "lockPointer": true,     // keep the pointer still in scroll and volume layers
        "pointerBadge": true,    // a small scroll badge next to the locked pointer
        "badgeSpeed": true,      // ...with a ring showing how fast you're scrolling (or the volume)
        "showPresses": true,     // pop up the button you press next to the pointer
        "pressColors": true,     // ...in Xbox colours (off: black and white, like the menu bar)
        "training": false,       // ...and say what each press did, to learn your layout
        "badgeHidesOnMove": true,  // hide it while another mouse moves the pointer
        "badgeReturn": 1.0,
        "badgeWaitsForProteus": true,  // after another mouse moves, wait for Proteus input      // s the pointer must be still before the badge comes back
        "hidePointer": false,    // hide the pointer in stick layers
        "yieldAfter": 0.04,      // s: other mice take over once the stick has been still this long
        "smoothing": 0.06,       // seconds to ease scroll speed changes
        "scrollStyle": ScrollStyle.smooth.rawValue,   // how scroll events look to apps
        "glide": false,          // keep scrolling briefly after the stick is let go
        "glideLength": 0.45,     // how long the glide lasts (time constant, seconds)
        "keepStats": true,       // fun usage stats, stored only on this Mac
        "statsUnits": StatsUnits.automatic.rawValue,
        "checkUpdates": true,    // look for a newer release on GitHub once a day
        "sound": false,          // off by default
        "soundVolume": 0.5,
        // Controller (Xbox) mode
        "gipTriggerPage": Int(Trigger.gipPage),   // its mode button: the left stick click (L3)
        "gipTriggerUsage": Int(GIPButton.l3.rawValue),
        "gipPointerSpeed": 1600.0,   // pixels per second at full tilt in pointer layers
        "gipDeadZone": 0.12,         // fraction of full tilt; an absolute stick rests a little off center
        "gamepadUse": GamepadUse.ask.rawValue,   // other gamepads: ask when the first one connects
        "trainingUntil": 0.0,        // training mode turns itself off after this (seconds since 1970; 0 = it doesn't)
    ]

    @Published var trigger: Trigger {
        didSet {
            guard !loading else { return }
            d.set(Int(trigger.page), forKey: "triggerPage"); d.set(Int(trigger.usage), forKey: "triggerUsage")
            d.set(true, forKey: "triggerChosen")
        }
    }
    /// The mode button in controller (Xbox) mode. Separate from `trigger`, so the HID
    /// setting stays as it is and both work when both kinds of dongle are plugged in.
    @Published var gipTrigger: Trigger {
        didSet {
            guard !loading else { return }
            d.set(Int(gipTrigger.page), forKey: "gipTriggerPage"); d.set(Int(gipTrigger.usage), forKey: "gipTriggerUsage")
        }
    }
    @Published var gipPointerSpeed: Double { didSet { guard !loading else { return }; d.set(gipPointerSpeed, forKey: "gipPointerSpeed") } }
    @Published var gipDeadZone: Double { didSet { guard !loading else { return }; d.set(gipDeadZone, forKey: "gipDeadZone") } }
    @Published var gamepadUse: GamepadUse { didSet { guard !loading else { return }; d.set(gamepadUse.rawValue, forKey: "gamepadUse") } }

    func isModeButton(_ t: Trigger) -> Bool { t == trigger || t == gipTrigger }

    /// The first time a dongle works in controller mode, give its buttons the Mac
    /// defaults (Remap.controllerDefaults), unless controller buttons are already
    /// remapped. Only once, so removing them sticks. HID remaps are left alone.
    func addControllerDefaults() {
        guard !d.bool(forKey: "gipDefaultsAdded") else { return }
        d.set(true, forKey: "gipDefaultsAdded")
        guard !remaps.contains(where: { $0.from?.isGIP == true }) else { return }
        remaps += Remap.controllerDefaults.map { var r = $0; r.id = UUID(); return r }
    }

    /// Button remaps. Kept by "Restore defaults".
    @Published var remaps: [Remap] {
        didSet { guard !loading else { return }; if let data = try? JSONEncoder().encode(remaps) { d.set(data, forKey: "remaps") } }
    }
    /// Apps (bundle ids) where Proteus Mac stands aside while they're in front.
    @Published var offApps: [String] {
        didSet {
            guard !loading else { return }
            if let data = try? JSONEncoder().encode(offApps) { d.set(data, forKey: "offApps") }
            Engine.shared.appChanged()
        }
    }
    @Published var behavior: ButtonBehavior { didSet { guard !loading else { return }; d.set(behavior.rawValue, forKey: "behavior") } }
    @Published var topSpeed: Double { didSet { guard !loading else { return }; d.set(topSpeed, forKey: "topSpeed") } }
    @Published var curve: Double { didSet { guard !loading else { return }; d.set(curve, forKey: "curve") } }
    @Published var deadZone: Double { didSet { guard !loading else { return }; d.set(deadZone, forKey: "deadZone") } }
    @Published var horizontal: Bool { didSet { guard !loading else { return }; d.set(horizontal, forKey: "horizontal") } }
    @Published var axisLock: Bool { didSet { guard !loading else { return }; d.set(axisLock, forKey: "axisLock") } }
    @Published var reverse: Bool { didSet { guard !loading else { return }; d.set(reverse, forKey: "reverse") } }
    @Published var boost: Bool { didSet { guard !loading else { return }; d.set(boost, forKey: "boost") } }
    @Published var boostThreshold: Double { didSet { guard !loading else { return }; d.set(boostThreshold, forKey: "boostThreshold") } }
    @Published var boostRamp: Double { didSet { guard !loading else { return }; d.set(boostRamp, forKey: "boostRamp") } }
    @Published var maxBoost: Double { didSet { guard !loading else { return }; d.set(maxBoost, forKey: "maxBoost") } }
    @Published var stickMax: Double { didSet { guard !loading else { return }; d.set(stickMax, forKey: "stickMax") } }
    @Published var indicator: Indicator { didSet { guard !loading else { return }; d.set(indicator.rawValue, forKey: "indicator") } }
    @Published var hudPlace: HUDPlace { didSet { guard !loading else { return }; d.set(hudPlace.rawValue, forKey: "hudPlace") } }
    /// The layers, in the order the mode button cycles through them.
    @Published var layers: [Layer] {
        didSet { guard !loading else { return }; if let data = try? JSONEncoder().encode(layers) { d.set(data, forKey: "layers") } }
    }
    @Published var volumeRate: Double { didSet { guard !loading else { return }; d.set(volumeRate, forKey: "volumeRate") } }
    @Published var smoothing: Double { didSet { guard !loading else { return }; d.set(smoothing, forKey: "smoothing") } }
    @Published var scrollStyle: ScrollStyle { didSet { guard !loading else { return }; d.set(scrollStyle.rawValue, forKey: "scrollStyle") } }
    @Published var glide: Bool { didSet { guard !loading else { return }; d.set(glide, forKey: "glide") } }
    @Published var glideLength: Double { didSet { guard !loading else { return }; d.set(glideLength, forKey: "glideLength") } }
    @Published var statsUnits: StatsUnits { didSet { guard !loading else { return }; d.set(statsUnits.rawValue, forKey: "statsUnits") } }
    @Published var keepStats: Bool { didSet { guard !loading else { return }; d.set(keepStats, forKey: "keepStats") } }
    @Published var checkUpdates: Bool { didSet { guard !loading else { return }; d.set(checkUpdates, forKey: "checkUpdates") } }
    @Published var linkLayers: Bool { didSet { guard !loading else { return }; d.set(linkLayers, forKey: "linkLayers") } }
    @Published var blockUnmapped: Bool { didSet { guard !loading else { return }; d.set(blockUnmapped, forKey: "blockUnmapped") } }
    @Published var lockPointer: Bool {
        didSet { guard !loading else { return }; d.set(lockPointer, forKey: "lockPointer"); Engine.shared.updateFreeze() }
    }
    @Published var yieldAfter: Double { didSet { guard !loading else { return }; d.set(yieldAfter, forKey: "yieldAfter") } }
    @Published var hidePointer: Bool {
        didSet { guard !loading else { return }; d.set(hidePointer, forKey: "hidePointer"); Engine.shared.updateFreeze() }
    }
    @Published var badgeHidesOnMove: Bool { didSet { guard !loading else { return }; d.set(badgeHidesOnMove, forKey: "badgeHidesOnMove") } }
    @Published var badgeWaitsForProteus: Bool { didSet { guard !loading else { return }; d.set(badgeWaitsForProteus, forKey: "badgeWaitsForProteus") } }
    @Published var badgeReturn: Double { didSet { guard !loading else { return }; d.set(badgeReturn, forKey: "badgeReturn") } }
    @Published var pointerBadge: Bool { didSet { guard !loading else { return }; d.set(pointerBadge, forKey: "pointerBadge") } }
    @Published var badgeSpeed: Bool { didSet { guard !loading else { return }; d.set(badgeSpeed, forKey: "badgeSpeed") } }
    @Published var showPresses: Bool { didSet { guard !loading else { return }; d.set(showPresses, forKey: "showPresses") } }
    @Published var pressColors: Bool { didSet { guard !loading else { return }; d.set(pressColors, forKey: "pressColors") } }
    @Published var training: Bool {
        didSet { guard !loading else { return }; d.set(training, forKey: "training"); trainingUntil = 0 }   // set by hand: no end
    }
    /// Each controller's sticks, by Prefs.controllerKey: "proteus", or a gamepad's name.
    @Published var stickJobs: [String: StickJobs] {
        didSet { guard !loading else { return }; if let data = try? JSONEncoder().encode(stickJobs) { d.set(data, forKey: "stickJobs") } }
    }
    static let proteusKey = "proteus"
    static func padKey(_ name: String) -> String { "pad:" + name }
    /// A controller's name, from its key.
    static func controllerName(_ key: String) -> String { key == proteusKey ? "Proteus" : String(key.dropFirst(4)) }
    func jobs(_ key: String) -> StickJobs { stickJobs[key] ?? StickJobs() }
    func setJobs(_ key: String, _ jobs: StickJobs) { stickJobs[key] = jobs.isEmpty ? nil : jobs }
    @Published var trainingUntil: Double { didSet { guard !loading else { return }; d.set(trainingUntil, forKey: "trainingUntil") } }
    /// Training mode for a while (Setup's "First week"), then it turns itself off.
    func train(for seconds: Double) {
        training = true
        trainingUntil = Date().timeIntervalSince1970 + seconds
    }
    /// Turn training mode off once its time is up. Called every second; cheap.
    func expireTraining() {
        if trainingUntil > 0, Date().timeIntervalSince1970 > trainingUntil { training = false }
    }
    @Published var sound: Bool { didSet { guard !loading else { return }; d.set(sound, forKey: "sound") } }
    @Published var soundVolume: Double { didSet { guard !loading else { return }; d.set(soundVolume, forKey: "soundVolume") } }

    private init() {
        d.register(defaults: Self.factory)
        trigger = .backspace; gipTrigger = .gipStickClick; gipPointerSpeed = 0; gipDeadZone = 0; gamepadUse = .ask; remaps = []; offApps = []; behavior = .toggle; indicator = .automatic; hudPlace = .pointer
        topSpeed = 0; curve = 0; deadZone = 0; horizontal = false; axisLock = false; reverse = false
        boost = false; boostThreshold = 0; boostRamp = 0; maxBoost = 0; stickMax = 0; sound = false
        soundVolume = 0; volumeRate = 0; layers = []; lockPointer = true; pointerBadge = true; badgeSpeed = true; showPresses = true; pressColors = true; training = false; trainingUntil = 0; stickJobs = [:]; badgeHidesOnMove = true; badgeReturn = 1; badgeWaitsForProteus = true; hidePointer = false; yieldAfter = 0; linkLayers = false; blockUnmapped = true; checkUpdates = true; keepStats = true; statsUnits = .automatic; smoothing = 0; scrollStyle = .trackpad; glide = false; glideLength = 0
        load()
    }

    /// True while reading settings, so reading doesn't write them all back. (Writing them
    /// would freeze today's defaults in place and hide better defaults in later versions.)
    private var loading = false

    private func load() {
        loading = true
        defer { loading = false }
        // Settings from 1.2 and earlier named the mode key; carry it over once.
        let oldKeys: [String: Int] = ["forwardDelete": 0x4C, "f13": 0x68, "f14": 0x69, "f15": 0x6A,
                                      "f16": 0x6B, "f17": 0x6C, "f18": 0x6D, "f19": 0x6E]
        if let old = d.string(forKey: "toggleKey") {
            if let usage = oldKeys[old] { d.set(0x07, forKey: "triggerPage"); d.set(usage, forKey: "triggerUsage") }
            d.removeObject(forKey: "toggleKey")
        }
        trigger = Trigger(page: UInt32(d.integer(forKey: "triggerPage")), usage: UInt32(d.integer(forKey: "triggerUsage")))
        // 1.4 and earlier saved Backspace as if it were chosen. Unless someone picked a
        // button since, use the stick click (E), the new default.
        if trigger == .backspace, !d.bool(forKey: "triggerChosen") {
            d.removeObject(forKey: "triggerPage"); d.removeObject(forKey: "triggerUsage")
            trigger = .stickClick
        }
        gipTrigger = Trigger(page: UInt32(d.integer(forKey: "gipTriggerPage")), usage: UInt32(d.integer(forKey: "gipTriggerUsage")))
        gipPointerSpeed = d.double(forKey: "gipPointerSpeed")
        gipDeadZone = d.double(forKey: "gipDeadZone")
        gamepadUse = GamepadUse(rawValue: d.string(forKey: "gamepadUse") ?? "") ?? .ask
        remaps = d.data(forKey: "remaps").flatMap { try? JSONDecoder().decode([Remap].self, from: $0) } ?? []
        if d.bool(forKey: "demo"), remaps.isEmpty {   // sample remaps for documentation screenshots
            remaps = [Remap(from: Trigger(page: 7, usage: 0x1B), to: Output(kind: .mouse, button: 1)),
                      Remap(from: Trigger(page: 7, usage: 0x1C), to: Output(kind: .key, key: 0x07, command: true, control: true)),
                      Remap(from: Trigger(page: 7, usage: 0x2C), to: Output(kind: .action, system: .missionControl))]
        }
        offApps = d.data(forKey: "offApps").flatMap { try? JSONDecoder().decode([String].self, from: $0) } ?? []
        behavior = ButtonBehavior(rawValue: d.string(forKey: "behavior") ?? "") ?? .toggle
        indicator = Indicator(rawValue: d.string(forKey: "indicator") ?? "") ?? .iconOnly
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
        lockPointer = d.bool(forKey: "lockPointer")
        blockUnmapped = d.bool(forKey: "blockUnmapped")
        linkLayers = d.bool(forKey: "linkLayers")
        checkUpdates = d.bool(forKey: "checkUpdates")
        keepStats = d.bool(forKey: "keepStats")
        statsUnits = StatsUnits(rawValue: d.string(forKey: "statsUnits") ?? "") ?? .automatic
        smoothing = d.double(forKey: "smoothing")
        scrollStyle = ScrollStyle(rawValue: d.string(forKey: "scrollStyle") ?? "") ?? .smooth
        glide = d.bool(forKey: "glide")
        glideLength = d.double(forKey: "glideLength")
        pointerBadge = d.bool(forKey: "pointerBadge")
        trainingUntil = d.double(forKey: "trainingUntil")
        stickJobs = d.data(forKey: "stickJobs").flatMap { try? JSONDecoder().decode([String: StickJobs].self, from: $0) } ?? [:]
        // 1.12 builds had one setting for every controller: it becomes the Proteus's.
        if let l = d.string(forKey: "leftStick"), let r = d.string(forKey: "rightStick") {
            let old = StickJobs(left: StickAction(rawValue: l), right: StickAction(rawValue: r))
            if !old.isEmpty, stickJobs[Self.proteusKey] == nil { stickJobs[Self.proteusKey] = old; d.set(try? JSONEncoder().encode(stickJobs), forKey: "stickJobs") }
            d.removeObject(forKey: "leftStick"); d.removeObject(forKey: "rightStick")
        }
        badgeSpeed = d.bool(forKey: "badgeSpeed")
        showPresses = d.bool(forKey: "showPresses")
        pressColors = d.bool(forKey: "pressColors")
        training = d.bool(forKey: "training")
        badgeHidesOnMove = d.bool(forKey: "badgeHidesOnMove")
        badgeReturn = d.double(forKey: "badgeReturn")
        badgeWaitsForProteus = d.bool(forKey: "badgeWaitsForProteus")
        hidePointer = d.bool(forKey: "hidePointer")
        yieldAfter = d.double(forKey: "yieldAfter")
        sound = d.bool(forKey: "sound")
        if let data = d.data(forKey: "layers"), let saved = try? JSONDecoder().decode([Layer].self, from: data), !saved.isEmpty {
            layers = saved
        } else {
            // First run, or settings from 1.3 and earlier: Pointer, then the one mode they had.
            let old = d.string(forKey: "stickAction") == "volume" ? StickAction.volume : .scroll
            layers = [Layer(name: "Pointer", stick: .pointer, sound: d.string(forKey: "soundPointer") ?? "Pop"),
                      Layer(name: old == .volume ? "Volume" : "Scroll", stick: old,
                            sound: d.string(forKey: "soundScroll") ?? "Tink")]
            // Save them now, so their IDs stay the same (a layer's own button points at its ID).
            if let data = try? JSONEncoder().encode(layers) { d.set(data, forKey: "layers") }
        }
        soundVolume = d.double(forKey: "soundVolume")
    }

    /// Restore everything except the learned stick range.
    /// Everything back to how a fresh install starts: settings, layers, remaps,
    /// the switch button and the learned stick range.
    func resetToFactory() {
        let all = Array(Self.factory.keys) + ["layers", "remaps", "offApps", "stickJobs", "triggerChosen", "toggleKey", "stickAction",
                                              "soundScroll", "soundPointer", "trackpadStyle", "aurora", "reverse",
                                              "gipDefaultsAdded"]
        for key in all { d.removeObject(forKey: key) }
        load()
    }

    // MARK: Sharing settings

    /// Settings as JSON, to save and share. Leaves out the stick range, which
    /// belongs to one controller.
    func exportData() -> Data? {
        var settings: [String: Any] = [:]
        for key in Self.factory.keys where key != "stickMax" {
            if let value = d.object(forKey: key) { settings[key] = value }
        }
        var file: [String: Any] = ["app": "Proteus Mac", "format": 1, "settings": settings]
        for (key, value) in [("layers", try? JSONEncoder().encode(layers)), ("remaps", try? JSONEncoder().encode(remaps)),
                             ("offApps", try? JSONEncoder().encode(offApps)),
                             ("stickJobs", try? JSONEncoder().encode(stickJobs))] {
            if let value, let json = try? JSONSerialization.jsonObject(with: value) { file[key] = json }
        }
        return try? JSONSerialization.data(withJSONObject: file, options: [.prettyPrinted, .sortedKeys])
    }

    /// Load settings exported from Proteus Mac. Returns false if the file isn't one.
    func importData(_ data: Data) -> Bool {
        guard let file = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              file["app"] as? String == "Proteus Mac" else { return false }
        if let settings = file["settings"] as? [String: Any] {
            for (key, value) in settings where Self.factory[key] != nil && key != "stickMax" {
                // Only take values of the right kind.
                let expected = Self.factory[key]!
                if (expected is String && value is String) || (expected is NSNumber && value is NSNumber) {
                    d.set(value, forKey: key)
                }
            }
        }
        for key in ["layers", "remaps", "offApps", "stickJobs"] {
            if let json = file[key], let raw = try? JSONSerialization.data(withJSONObject: json) {
                let valid = key == "layers" ? (try? JSONDecoder().decode([Layer].self, from: raw)).map { !$0.isEmpty } ?? false
                          : key == "offApps" ? (try? JSONDecoder().decode([String].self, from: raw)) != nil
                          : key == "stickJobs" ? (try? JSONDecoder().decode([String: StickJobs].self, from: raw)) != nil
                                             : (try? JSONDecoder().decode([Remap].self, from: raw)) != nil
                if valid { d.set(raw, forKey: key) }
            }
        }
        if settings(file)?["triggerUsage"] != nil { d.set(true, forKey: "triggerChosen") }
        load()
        return true
    }

    private func settings(_ file: [String: Any]) -> [String: Any]? { file["settings"] as? [String: Any] }
}

/// One stick of a controller in use, as the Overview shows it.
struct LiveStick: Equatable, Identifiable {
    var id: String          // controller key + side
    var controller: String  // "Proteus", or the gamepad's name
    var left: Bool
    var point: CGPoint      // -1...1 on each axis, y down
    var job: StickAction?   // its own job (Controller → Sticks), or nil: it follows the layer
}

/// A button press and what it did, shown live on the Buttons page.
struct LastPress: Equatable {
    var trigger: Trigger
    var source: String = Prefs.proteusKey   // which controller (Prefs.proteusKey or a gamepad's key)
    var result: String
    var mapped: Bool    // it did something (a remap, the mode button, Detect)
    var seq: Int        // counts presses, so pressing the same button again still flashes
}

/// What the app is doing right now, for the menu bar icon and the windows.
final class Live: ObservableObject {
    static let shared = Live()
    @Published var layerSource = Prefs.proteusKey   // the controller whose layer is shown (used last)
    @Published var layerIndex = 0
    @Published var action = StickAction.pointer   // what the stick does in the current layer
    @Published var layerName = "Pointer"
    @Published var connected = false          // a dongle we can read, in either mode
    @Published var hidConnected = false       // ...in HID mode
    @Published var gipOpen = false            // ...in controller (Xbox) mode, opened and started
    @Published var gipLinked = false          // that dongle says a controller is connected to it
    @Published var gipBattery: Int?           // gamepad mode: the dongle's battery level, 0 (low) to 3 (full)
    @Published var cable: CableInfo?          // the controller on its USB cable: details, blocks, battery
    @Published var gipError: String?          // why a controller-mode dongle couldn't be opened
    @Published var gipAsleep = false          // controller-mode dongles all say no controller is connected
    @Published var inputMonitoring = false
    @Published var accessibility = false
    @Published var hidOpen = false
    @Published var heardInput = false
    @Published var controllerActive = false   // heard from the controller in the last minute
    @Published var usbProducts: Set<Int> = []  // Byowave USB devices plugged in (6 = dongle HID, 5 = dongle Xbox, 2 = charger)
    @Published var pointerFrozen = false    // the Proteus's pointer is frozen at the source       // the controller (not just the dongle) has sent something
    @Published var karabinerRunning = false
    @Published var gamepads: [GamepadInfo] = []   // other gamepads macOS knows about, in use or not
    @Published var held: Set<Trigger> = []        // Proteus (and gamepad) buttons down right now
    @Published var lastPress: LastPress?          // the latest press and what it did, for the Buttons page
    @Published var testing = false                // Buttons → Try it: presses only show what they'd do
    @Published var permissionLost = false         // a permission was turned off while running: Setup says so
    @Published var testingApp: String?            // ...as if this app were in front (the Buttons page's app filter)
    @Published var frontApp: String?              // bundle id of the app in front
    @Published var lastApp: String?               // ...and of the last one that wasn't Proteus Mac
    @Published var standingAside: String?         // the app in front is in "Turn off in these apps": its id
    @Published var tapOn = false
    @Published var pane = UserDefaults.standard.string(forKey: "startPane") ?? "overview"   // Settings page shown
    @Published var learning: UUID?       // which Detect button is waiting for a press
    @Published var stick = CGPoint.zero   // -1...1 on each axis, y down
    @Published var sticks: [LiveStick] = []   // controller mode: every stick in use, raw, for the Overview
    @Published var speed = 0.0           // pixels per second
    @Published var boost = 1.0

    /// Only controller-mode dongles here, working: those are read over USB directly, so
    /// Input Monitoring isn't needed (Accessibility still is, to post the clicks and motion).
    /// How the Proteus is talking to this Mac right now, for the mode badge.
    var modeName: String? {
        let gip = gipOpen, hid = hidConnected
        if gip && hid { return "Gamepad + HID mode" }
        if gip { return "Gamepad mode" }
        if hid { return "HID mode" }
        return nil
    }
    /// A dongle is plugged in but the controller isn't talking to it: off or asleep.
    /// Controller mode knows for sure (the dongle's status packets); in HID mode it
    /// means nothing has been heard since the dongle was plugged in.
    var controllerAsleep: Bool {
        // Another gamepad is in use: something is working, so don't look asleep.
        if !gamepads.isEmpty && Prefs.shared.gamepadUse == .on { return false }
        if gipOpen && !hidConnected { return gipAsleep }
        if hidConnected && !gipOpen { return !heardInput }
        return false
    }
    var controllerModeOnly: Bool { gipOpen && !hidConnected && !usbProducts.contains(proteusHIDProduct) }
    var ready: Bool { tapOn && (hidOpen || controllerModeOnly) }

    /// Assign only when different, so SwiftUI and the menu bar don't redraw for nothing.
    func set<T: Equatable>(_ path: ReferenceWritableKeyPath<Live, T>, _ value: T) {
        if self[keyPath: path] != value { self[keyPath: path] = value }
    }
}
