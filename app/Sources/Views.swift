// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Joshua Gourneau
//
// The Settings and Setup windows.

import AppKit
import IOKit.hid
import SwiftUI
import ServiceManagement

// MARK: Settings

struct SettingsView: View {
    @ObservedObject var prefs = Prefs.shared
    @ObservedObject var live = Live.shared
    var openSetup: () -> Void
    @State private var openAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        Form {
            Section {
                HStack(spacing: 20) {
                    StickPreview(point: live.stick, deadZone: prefs.deadZone,
                                 threshold: prefs.boost ? prefs.boostThreshold : nil,
                                 active: live.scrollMode)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(status).font(.headline)
                        Text(live.connected ? "Move the stick to see how it responds."
                                            : "Connect the Proteus dongle in HID mode.")
                            .foregroundStyle(.secondary)
                        Text("Scroll speed  \(Int(live.speed)) px/s").monospacedDigit()
                        Text(String(format: "Hold boost  %.1f×", live.boost)).monospacedDigit()
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 4)
            } header: {
                Text("Live")
            }

            Section {
                Picker("Mode button sends", selection: $prefs.toggleKey) {
                    ForEach(ToggleKey.allCases) { Text($0.title).tag($0) }
                }
                Picker("Mode button", selection: $prefs.behavior) {
                    Text("Press to switch").tag(ButtonBehavior.toggle)
                    Text("Hold to scroll").tag(ButtonBehavior.hold)
                }
                .pickerStyle(.segmented)
            } header: {
                Text("Mode button")
            } footer: {
                Text("Set the same key for the mode button in the Proteus app. Only the Proteus's key is used; your keyboard's key still types.")
            }

            Section {
                SliderRow(title: "Top speed", value: $prefs.topSpeed, range: 300...6000) { "\(Int($0)) px/s" }
                SliderRow(title: "Response curve", value: $prefs.curve, range: 1...3.5) {
                    $0 < 1.3 ? "Linear" : $0 < 2.3 ? String(format: "Gentle start (%.1f)", $0) : String(format: "Precise (%.1f)", $0)
                }
                SliderRow(title: "Dead zone", value: $prefs.deadZone, range: 0...0.4) { "\(Int($0 * 100))%" }
                Toggle("Scroll sideways too", isOn: $prefs.horizontal)
                Toggle("Lock to one direction at a time", isOn: $prefs.axisLock).disabled(!prefs.horizontal)
                Toggle("Reverse direction", isOn: $prefs.reverse)
            } header: {
                Text("Scrolling")
            } footer: {
                Text("The further you push the stick, the faster it scrolls. A higher curve gives finer control for small pushes.")
            }

            Section {
                Toggle("Speed up while held at full tilt", isOn: $prefs.boost)
                Group {
                    SliderRow(title: "Counts as full tilt from", value: $prefs.boostThreshold, range: 0.5...1) { "\(Int($0 * 100))%" }
                    SliderRow(title: "Time to top boost", value: $prefs.boostRamp, range: 0.3...5) { String(format: "%.1f s", $0) }
                    SliderRow(title: "Top boost", value: $prefs.maxBoost, range: 1.5...10) { String(format: "%.1f×", $0) }
                }
                .disabled(!prefs.boost)
            } header: {
                Text("Hold to accelerate")
            } footer: {
                Text("Keep the stick pushed to the edge and scrolling keeps getting faster, up to the top boost. Ease off and it drops back.")
            }

            Section {
                LabeledContent("Full tilt", value: "\(Int(prefs.stickMax)) per report")
                HStack {
                    Text("Learned automatically. If the preview never reaches the edge, reset it and push the stick all the way once.")
                        .font(.callout).foregroundStyle(.secondary)
                    Spacer()
                    Button("Reset") { prefs.stickMax = 1 }
                }
            } header: {
                Text("Stick range")
            }

            Section {
                Picker("Show the mode with", selection: $prefs.indicator) {
                    ForEach(Indicator.allCases) { option in
                        Text(option.title).tag(option)
                            .disabled(option == .aurora && Aurora.path == nil)
                    }
                }
                if prefs.indicator == .hud || (prefs.indicator != .iconOnly && Aurora.path == nil) {
                    Picker("Pop-up position", selection: $prefs.hudPlace) {
                        Text("Next to the pointer").tag(HUDPlace.pointer)
                        Text("Bottom of the screen").tag(HUDPlace.bottom)
                    }
                }
                Toggle("Play a sound", isOn: $prefs.sound)
                Button("Preview") { Feedback.modeChanged(scroll: !live.scrollMode) }
            } header: {
                Text("Indicator")
            } footer: {
                Text("The menu bar icon always shows the mode: a stick for pointer, arrows for scroll. Aurora Glass is at auroraglass.app.")
            }

            Section {
                Toggle("Open at login", isOn: $openAtLogin)
                    .onChange(of: openAtLogin) { on in
                        if on { try? SMAppService.mainApp.register() } else { try? SMAppService.mainApp.unregister() }
                    }
                HStack {
                    Button("Setup & permissions…", action: openSetup)
                    Spacer()
                    Button("Restore defaults") { prefs.reset() }
                }
            } header: {
                Text("General")
            }
        }
        .formStyle(.grouped)
        .frame(width: 520, height: 720)
    }

    var status: String {
        if !live.ready { return "Needs setup" }
        if !live.connected { return "Proteus not connected" }
        return live.scrollMode ? "Scroll mode" : "Pointer mode"
    }
}

struct SliderRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let format: (Double) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title)
                Spacer()
                Text(format(value)).monospacedDigit().foregroundStyle(.secondary)
            }
            Slider(value: $value, in: range).labelsHidden()
        }
    }
}

/// The stick's position, the dead zone and the full-tilt ring.
struct StickPreview: View {
    var point: CGPoint
    var deadZone: Double
    var threshold: Double?
    var active: Bool
    private let size: CGFloat = 112

    var body: some View {
        ZStack {
            Circle().fill(Color.primary.opacity(0.06))
            Circle().strokeBorder(Color.primary.opacity(0.25), lineWidth: 1)
            Circle().fill(Color.primary.opacity(0.10))
                .frame(width: size * deadZone, height: size * deadZone)
            if let threshold {
                Circle().stroke(Color.orange.opacity(0.7), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    .frame(width: size * threshold, height: size * threshold)
            }
            Circle().fill(active ? Color.accentColor : Color.secondary)
                .frame(width: 18, height: 18)
                .offset(x: point.x * (size / 2 - 9), y: point.y * (size / 2 - 9))
                .animation(.linear(duration: 1.0 / 30), value: point)
        }
        .frame(width: size, height: size)
        .accessibilityLabel("Stick position")
    }
}

// MARK: Setup

struct SetupView: View {
    @ObservedObject var live = Live.shared
    @ObservedObject var prefs = Prefs.shared
    var close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 14) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 64, height: 64)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Set up Proteus Scroll").font(.title2.bold())
                    Text("Three steps. This window checks them off as you go.")
                        .foregroundStyle(.secondary)
                }
            }

            Step(number: 1, done: live.inputMonitoring && live.hidOpen, title: "Allow Input Monitoring",
                 detail: "Lets Proteus Scroll read the Proteus's stick and buttons, so it can tell them apart from your keyboard and trackpad. It only listens to the Proteus and never records or sends anything.") {
                if live.inputMonitoring && !live.hidOpen {
                    Text("Allowed. macOS needs the app to restart to finish.").font(.callout)
                    Button("Restart Proteus Scroll") { AppDelegate.relaunch() }
                } else if !live.inputMonitoring {
                    Button("Open Input Monitoring Settings") {
                        IOHIDRequestAccess(kIOHIDRequestTypeListenEvent)
                        openPrivacy("Privacy_ListenEvent")
                    }
                    Text("Turn on Proteus Scroll in the list.").font(.callout).foregroundStyle(.secondary)
                }
            }

            Step(number: 2, done: live.accessibility && live.tapOn, title: "Allow Accessibility",
                 detail: "Lets Proteus Scroll turn the stick's movement into scrolling and stop the mode button from typing.") {
                if !live.accessibility {
                    Button("Open Accessibility Settings") {
                        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
                        openPrivacy("Privacy_Accessibility")
                    }
                    Text("Turn on Proteus Scroll in the list. If it isn't there, click + and choose it from Applications.")
                        .font(.callout).foregroundStyle(.secondary)
                }
            }

            Step(number: 3, done: live.connected, title: "Connect the Proteus in HID mode",
                 detail: "In the Proteus app, switch to HID mode, set the stick to mouse and the mode button to \(prefs.toggleKey.title). Plug the controller's charger cable into this Mac to configure it, and the dongle to use it.") {
                if !live.connected {
                    Button("Open the Proteus app") { NSWorkspace.shared.open(URL(string: "https://proteusapp.byowave.com/proteus")!) }
                    Text("Using Karabiner-Elements too? Turn off “Modify events” for the Proteus in Karabiner → Devices, or it hides the Proteus from this app.")
                        .font(.callout).foregroundStyle(.secondary)
                }
            }

            if live.ready && live.connected {
                HStack(spacing: 10) {
                    Image(nsImage: MenuIcon.image(scroll: live.scrollMode, ready: true))
                    Text("All set. Press the mode button to try it. Now in \(live.scrollMode ? "scroll" : "pointer") mode.")
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.green.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
            }

            HStack {
                Spacer()
                Button(live.ready && live.connected ? "Done" : "Close", action: close)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 540)
    }

    func openPrivacy(_ pane: String) {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)")!)
    }
}

struct Step<Actions: View>: View {
    let number: Int
    let done: Bool
    let title: String
    let detail: String
    @ViewBuilder var actions: Actions

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle().fill(done ? Color.green : Color.secondary.opacity(0.2)).frame(width: 26, height: 26)
                if done {
                    Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
                } else {
                    Text("\(number)").font(.system(size: 13, weight: .semibold))
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.headline)
                Text(detail).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                if !done { actions }
            }
        }
    }
}
