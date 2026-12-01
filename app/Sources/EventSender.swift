// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 Joshua Gourneau
//
// Which device moved the pointer. Every hardware event macOS delivers carries the
// HID event it came from, and that names the device ("sender") that produced it.
// Mac Mouse Fix and Karabiner-Elements use the same two long-standing (but
// undocumented) functions for this. We look them up at run time, so if a future
// macOS drops them we simply fall back to timing (see Engine.filter).

import AppKit
import IOKit

enum EventSender {
    private typealias CopyHIDEvent = @convention(c) (UnsafeMutableRawPointer) -> UnsafeMutableRawPointer?
    private typealias GetSenderID = @convention(c) (UnsafeMutableRawPointer) -> UInt64

    private static let any = UnsafeMutableRawPointer(bitPattern: -2)   // RTLD_DEFAULT
    private static let copyHIDEvent: CopyHIDEvent? =
        dlsym(any, "CGEventCopyIOHIDEvent").map { unsafeBitCast($0, to: CopyHIDEvent.self) }
    private static let getSenderID: GetSenderID? =
        dlsym(any, "IOHIDEventGetSenderID").map { unsafeBitCast($0, to: GetSenderID.self) }

    private static var known: [UInt64: Bool?] = [:]   // sender → is it the Proteus (main thread only)

    /// true: the Proteus sent this. false: another device did. nil: can't tell
    /// (a synthetic event, or the functions aren't available).
    static func isProteus(_ event: CGEvent) -> Bool? {
        guard let copyHIDEvent, let getSenderID,
              let hid = copyHIDEvent(Unmanaged.passUnretained(event).toOpaque()) else { return nil }
        let sender = getSenderID(hid)
        Unmanaged<AnyObject>.fromOpaque(hid).release()
        guard sender != 0 else { return nil }
        if let answer = known[sender] { return answer }
        guard let device = describe(sender) else { return nil }
        // A virtual mouse (Karabiner-Elements, remote-control apps) may be passing the
        // Proteus's motion along, so it can't tell us anything: fall back to timing.
        let virtual = device.product.localizedCaseInsensitiveContains("virtual")
            || device.product.localizedCaseInsensitiveContains("karabiner")
        let answer: Bool? = virtual ? nil : device.vendor == byowaveVendor
        known[sender] = answer
        return answer
    }

    /// The vendor and product name of a registry entry, searching up to the device it
    /// belongs to (vendor 0 for built-in devices). nil if the entry is gone.
    static func describe(_ entryID: UInt64) -> (vendor: Int, product: String)? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IORegistryEntryIDMatching(entryID))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        let options = IOOptionBits(kIORegistryIterateRecursively | kIORegistryIterateParents)
        func find(_ key: String) -> Any? {
            IORegistryEntrySearchCFProperty(service, kIOServicePlane, key as CFString, kCFAllocatorDefault, options)
        }
        let vendor = (find("VendorID") as? Int) ?? (find("idVendor") as? Int) ?? 0
        return (vendor, (find("Product") as? String) ?? "")
    }
}
