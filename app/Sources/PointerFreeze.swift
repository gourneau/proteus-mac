// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 Joshua Gourneau
//
// Keeps the Proteus from moving the pointer in scroll and volume layers.
//
// macOS moves the pointer before any app sees the event, so dropping events
// can't stop it. Instead we turn the Proteus's own pointer resolution way up
// (per device, through the public IOHIDServiceClient API), so its stick barely
// moves the pointer at the source. Your trackpad and other mice are untouched.
// The original settings come back when you leave the layer, when the app quits,
// and at next launch if the app ever stopped mid-scroll.

import Foundation
import IOKit.hidsystem

enum PointerFreeze {
    private static let client = IOHIDEventSystemClientCreateSimpleClient(kCFAllocatorDefault)
    private static let resolutionKey = "HIDPointerResolution" as CFString
    private static let accelerationKey = "HIDMouseAcceleration" as CFString
    private static let frozenResolution = NSNumber(value: Int32(0x7FFF_0000))   // 32767 dpi: ~1% of normal
    private static let defaultResolution = NSNumber(value: Int32(400 << 16))    // macOS's usual mouse value
    private static let savedKey = "pointerFreezeSaved"
    private(set) static var frozen = false

    private static func proteusServices() -> [IOHIDServiceClient] {
        (IOHIDEventSystemClientCopyServices(client) as? [IOHIDServiceClient] ?? []).filter {
            (IOHIDServiceClientCopyProperty($0, "VendorID" as CFString) as? Int) == byowaveVendor &&
            (IOHIDServiceClientCopyProperty($0, "ProductID" as CFString) as? Int) == proteusHIDProduct &&
            IOHIDServiceClientCopyProperty($0, resolutionKey) != nil
        }
    }

    /// Returns true if the Proteus's pointer is now frozen at the source.
    @discardableResult
    static func freeze() -> Bool {
        let services = proteusServices()
        guard !services.isEmpty else { return false }
        if !frozen {   // remember the real settings (also on disk, in case we stop mid-scroll)
            let first = services[0]
            var saved: [String: Any] = [:]
            if let r = IOHIDServiceClientCopyProperty(first, resolutionKey) as? NSNumber { saved["res"] = r }
            if let a = IOHIDServiceClientCopyProperty(first, accelerationKey) as? NSNumber { saved["accel"] = a }
            UserDefaults.standard.set(saved, forKey: savedKey)
        }
        var ok = true
        for s in services {
            ok = IOHIDServiceClientSetProperty(s, resolutionKey, frozenResolution) && ok
            _ = IOHIDServiceClientSetProperty(s, accelerationKey, NSNumber(value: 0))   // linear: no speed-up
        }
        frozen = ok
        return ok
    }

    /// Put the Proteus's pointer settings back.
    static func thaw() {
        guard let saved = UserDefaults.standard.dictionary(forKey: savedKey) else { frozen = false; return }
        for s in proteusServices() {
            _ = IOHIDServiceClientSetProperty(s, resolutionKey, (saved["res"] as? NSNumber) ?? defaultResolution)
            if let a = saved["accel"] as? NSNumber { _ = IOHIDServiceClientSetProperty(s, accelerationKey, a) }
        }
        UserDefaults.standard.removeObject(forKey: savedKey)
        frozen = false
    }
}
