// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 Joshua Gourneau
//
// System volume for the optional "stick controls volume" action. Sets the
// default output's volume directly (smooth and analog). Outputs whose volume
// macOS can't set directly (some HDMI displays) fall back to volume key steps.

import AppKit
import AudioToolbox
import CoreAudio

enum SystemVolume {
    private static var volume = AudioObjectPropertyAddress(
        mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
        mScope: kAudioDevicePropertyScopeOutput, mElement: kAudioObjectPropertyElementMain)
    private static var mute = AudioObjectPropertyAddress(
        mSelector: kAudioDevicePropertyMute,
        mScope: kAudioDevicePropertyScopeOutput, mElement: kAudioObjectPropertyElementMain)

    /// The current default output, looked up each time so switching outputs just works.
    static func device() -> AudioObjectID? {
        var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice,
                                                 mScope: kAudioObjectPropertyScopeGlobal,
                                                 mElement: kAudioObjectPropertyElementMain)
        var id = AudioObjectID(0)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &id) == noErr,
              id != kAudioObjectUnknown else { return nil }
        return id
    }

    /// 0...1, or nil if this output has no volume we can read.
    static func get() -> Float? {
        guard let id = device(), AudioObjectHasProperty(id, &volume) else { return nil }
        var v = Float32(0)
        var size = UInt32(MemoryLayout<Float32>.size)
        return AudioObjectGetPropertyData(id, &volume, 0, nil, &size, &v) == noErr ? v : nil
    }

    /// Returns false if this output's volume can't be set directly.
    @discardableResult
    static func set(_ value: Float) -> Bool {
        guard let id = device(), AudioObjectHasProperty(id, &volume) else { return false }
        var settable = DarwinBoolean(false)
        guard AudioObjectIsPropertySettable(id, &volume, &settable) == noErr, settable.boolValue else { return false }
        var v = Float32(min(max(value, 0), 1))
        guard AudioObjectSetPropertyData(id, &volume, 0, nil, UInt32(MemoryLayout<Float32>.size), &v) == noErr else { return false }
        if v > 0, AudioObjectHasProperty(id, &mute) {   // turning it up unmutes, like the volume keys
            var off = UInt32(0)
            AudioObjectSetPropertyData(id, &mute, 0, nil, UInt32(MemoryLayout<UInt32>.size), &off)
        }
        return true
    }
}

/// System media keys, posted the way the keyboard's own keys are. Used only when
/// the output's volume can't be set directly; macOS shows its own volume display.
enum Media {
    /// One quarter-step (Shift-Option volume key): 1/64 of the range.
    static func volumeStep(up: Bool) {
        let key: Int32 = up ? 0 : 1   // NX_KEYTYPE_SOUND_UP / _DOWN
        for down in [true, false] {
            let state = down ? 0xA : 0xB
            let flags = NSEvent.ModifierFlags([.shift, .option]).rawValue | UInt(state << 8)
            guard let ev = NSEvent.otherEvent(with: .systemDefined, location: .zero,
                                              modifierFlags: NSEvent.ModifierFlags(rawValue: flags),
                                              timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: 0,
                                              context: nil, subtype: 8,
                                              data1: Int((key << 16) | Int32(state << 8)), data2: -1),
                  let cg = ev.cgEvent else { continue }
            cg.post(tap: .cghidEventTap)
        }
    }
}
