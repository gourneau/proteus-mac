// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 Joshua Gourneau
//
// Keeping the pointer still in scroll, volume, app switcher and Spaces layers.
//
// macOS moves the pointer before any app sees a mouse event, so dropping events
// can't stop it. Two ways that do, tried in this order:
//
// 1. Seize: open the Proteus's mouse device exclusively. While we hold it, macOS
//    gets no movement from it at all, and we still read the stick. Any normal app
//    may seize a mouse; only keyboards need root. So this works when the dongle's
//    mouse is its own HID device.
//
// 2. Warp with event suppression (the technique Mac Mouse Fix uses for its
//    pointer freeze): put the pointer back on every movement, with the "local
//    events suppression interval" at 70 ms. Each warp then pauses hardware
//    movement for a moment, so repeated warps keep the pointer completely still.
//    (Calling CGAssociateMouseAndMouseCursorPosition after a warp cancels that
//    pause, which is why an earlier version still let the pointer drift.)
//
// Optionally the pointer is also hidden, using WindowServer's
// "SetsCursorInBackground" connection property, as Barrier and Deskflow do.

import AppKit
import IOKit.hid

/// The suppression interval used while warping, and restoring the user's.
enum WarpSuppression {
    private static let interval: CFTimeInterval = 0.070
    private static let savedKey = "warpSuppressionSaved"

    static func engage() {
        guard let src = CGEventSource(stateID: .combinedSessionState) else { return }
        if UserDefaults.standard.object(forKey: savedKey) == nil {
            UserDefaults.standard.set(src.localEventsSuppressionInterval, forKey: savedKey)
        }
        src.localEventsSuppressionInterval = interval
    }

    /// Put the original interval back (also called at launch, after a crash).
    static func release() {
        guard let saved = UserDefaults.standard.object(forKey: savedKey) as? Double else { return }
        CGEventSource(stateID: .combinedSessionState)?.localEventsSuppressionInterval = saved
        UserDefaults.standard.removeObject(forKey: savedKey)
    }
}

/// Hiding the pointer while the app is in the background.
enum PointerVisibility {
    private static var hidden = false
    private static var allowed = false

    private static func allowInBackground() {
        guard !allowed else { return }
        allowed = true
        typealias MainConnection = @convention(c) () -> UInt32
        typealias SetProperty = @convention(c) (UInt32, UInt32, CFString, CFTypeRef) -> CGError
        let any = UnsafeMutableRawPointer(bitPattern: -2)   // RTLD_DEFAULT
        guard let main = dlsym(any, "CGSMainConnectionID"), let set = dlsym(any, "CGSSetConnectionProperty") else { return }
        let cid = unsafeBitCast(main, to: MainConnection.self)()
        _ = unsafeBitCast(set, to: SetProperty.self)(cid, cid, "SetsCursorInBackground" as CFString, kCFBooleanTrue)
    }

    static func hide() {
        guard !hidden else { return }
        allowInBackground()
        CGDisplayHideCursor(CGMainDisplayID())
        hidden = true
    }

    static func show() {
        guard hidden else { return }
        CGDisplayShowCursor(CGMainDisplayID())
        hidden = false
    }
}
