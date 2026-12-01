// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 Joshua Gourneau
//
// Fun, private usage stats: how far and how long you've scrolled, and how often
// you switch layers, press buttons and hop between apps. Stored only in this
// Mac's preferences; never sent anywhere. Turn it off in Settings → Stats.

import AppKit

final class Stats: ObservableObject {
    static let shared = Stats()

    enum Key: String, CaseIterable {
        case scrollPoints, scrollSeconds, layerSwitches, buttonPresses, appSteps, spaceSteps, volumeSeconds
    }

    @Published private(set) var total: [String: Double]
    @Published private(set) var today: [String: Double]

    private let d = UserDefaults.standard
    private var pending: [String: Double] = [:]
    private var flushScheduled = false

    private init() {
        total = d.dictionary(forKey: "stats.total") as? [String: Double] ?? [:]
        today = (d.dictionary(forKey: "stats.days") as? [String: [String: Double]])?[Stats.dayKey()] ?? [:]
        if d.bool(forKey: "demo") {   // sample numbers for documentation screenshots
            today = ["scrollPoints": 1_720_000, "scrollSeconds": 1_480, "layerSwitches": 64, "buttonPresses": 312,
                     "appSteps": 41, "spaceSteps": 12]
            total = today.mapValues { $0 * 23 }
        }
    }

    /// Count something. Cheap: values are gathered and saved every couple of seconds.
    func add(_ key: Key, _ amount: Double = 1) {
        guard Prefs.shared.keepStats, amount > 0, !d.bool(forKey: "demo") else { return }
        pending[key.rawValue, default: 0] += amount
        guard !flushScheduled else { return }
        flushScheduled = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in self?.flush() }
    }

    func flush() {
        flushScheduled = false
        guard !pending.isEmpty else { return }
        var days = d.dictionary(forKey: "stats.days") as? [String: [String: Double]] ?? [:]
        let key = Stats.dayKey()
        var day = days[key] ?? [:]
        for (k, v) in pending { total[k, default: 0] += v; day[k, default: 0] += v }
        pending.removeAll()
        days[key] = day
        // Keep the last 60 days.
        for old in days.keys.sorted().dropLast(60) { days.removeValue(forKey: old) }
        d.set(total, forKey: "stats.total")
        d.set(days, forKey: "stats.days")
        today = day
    }

    func reset() {
        pending.removeAll()
        total = [:]; today = [:]
        d.removeObject(forKey: "stats.total"); d.removeObject(forKey: "stats.days")
    }

    private static func dayKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    /// Millimetres per point on the main display, to turn scrolled points into real distance.
    static let mmPerPoint: Double = {
        let id = CGMainDisplayID()
        let mm = CGDisplayScreenSize(id).width
        let points = CGDisplayBounds(id).width
        return mm > 0 && points > 0 ? Double(mm / points) : 0.2
    }()
}

/// Turning numbers into something you can picture.
enum FunUnits {
    private typealias Unit = (one: String, many: String, size: Double)
    private static let distances: [Unit] = [
        ("banana", "bananas", 0.18), ("sheet of paper", "sheets of paper", 0.297), ("baseball bat", "baseball bats", 1.07),
        ("couch", "couches", 2.0), ("giraffe", "giraffes", 5.5), ("school bus", "school buses", 12),
        ("blue whale", "blue whales", 30), ("football field", "football fields", 91.4), ("Eiffel Tower", "Eiffel Towers", 330),
        ("Burj Khalifa", "Burj Khalifas", 828), ("Golden Gate Bridge", "Golden Gate Bridges", 2_737),
        ("Mount Everest", "Mount Everests", 8_849), ("marathon", "marathons", 42_195),
    ]
    private static let durations: [Unit] = [
        ("sneeze", "sneezes", 1), ("TikTok", "TikToks", 30), ("song", "songs", 210),
        ("sitcom episode", "sitcom episodes", 22 * 60), ("movie", "movies", 2 * 3600),
        ("transatlantic flight", "transatlantic flights", 7 * 3600),
    ]

    /// Metric or US units, as set in Settings → Stats (Automatic follows the Mac's region).
    static var usesMetric: Bool {
        switch Prefs.shared.statsUnits {
        case .metric: true
        case .us: false
        case .automatic: Locale.current.measurementSystem != .us
        }
    }

    static func distance(_ metres: Double) -> String {
        if usesMetric {
            if metres < 1 { return String(format: "%.0f cm", metres * 100) }
            if metres < 1000 { return String(format: metres < 10 ? "%.1f m" : "%.0f m", metres) }
            return String(format: "%.2f km", metres / 1000)
        }
        let feet = metres / 0.3048
        if feet < 3 { return String(format: "%.0f in", feet * 12) }
        if feet < 5280 { return String(format: feet < 100 ? "%.1f ft" : "%.0f ft", feet) }
        return String(format: "%.2f mi", feet / 5280)
    }

    /// "That's 3.2 Eiffel Towers." / "That's about one Eiffel Tower."
    static func distanceComparison(_ metres: Double) -> String? {
        guard metres > 0 else { return nil }
        return "That's " + phrase(metres, in: distances) + "."
    }

    static func duration(_ seconds: Double) -> String {
        let s = Int(seconds.rounded())
        if s < 60 { return "\(s) s" }
        if s < 3600 { return "\(s / 60) min \(s % 60) s" }
        return "\(s / 3600) h \((s % 3600) / 60) min"
    }

    static func durationComparison(_ seconds: Double) -> String? {
        guard seconds > 0 else { return nil }
        return "About as long as " + phrase(seconds, in: durations) + "."
    }

    private static func phrase(_ value: Double, in units: [Unit]) -> String {
        let unit = units.filter { value >= $0.size }.max { $0.size < $1.size } ?? units[0]
        let n = value / unit.size
        if n < 1.05 { return n < 0.95 ? "almost one \(unit.one)" : "about one \(unit.one)" }
        let amount = n < 10 ? String(format: "%.1f", n) : n < 1000 ? String(format: "%.0f", n)
            : n.formatted(.number.precision(.fractionLength(0)))
        return "\(amount) \(unit.many)"
    }
}
