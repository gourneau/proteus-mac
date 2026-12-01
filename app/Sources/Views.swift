// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 Joshua Gourneau
//
// The Settings and Setup windows. Built for macOS 26 and later: standard
// controls and a sidebar pick up Liquid Glass on their own, and glass is used
// for the few floating controls (status pill, primary buttons), not content.

import AppKit
import IOKit.hid
import ServiceManagement
import SwiftUI

// MARK: Settings

enum Pane: String, CaseIterable, Identifiable {
    case overview, scrolling, acceleration, modeButton, indicator, general
    var id: String { rawValue }
    var title: String {
        switch self {
        case .overview: "Overview"
        case .scrolling: "Scrolling"
        case .acceleration: "Acceleration"
        case .modeButton: "Mode"
        case .indicator: "Indicator"
        case .general: "General"
        }
    }
    var symbol: String {
        switch self {
        case .overview: "gamecontroller"
        case .scrolling: "arrow.up.and.down"
        case .acceleration: "gauge.with.dots.needle.67percent"
        case .modeButton: "button.programmable"
        case .indicator: "bell.badge"
        case .general: "gearshape"
        }
    }
}

struct SettingsView: View {
    var openSetup: () -> Void
    @State private var pane: Pane? = .overview

    var body: some View {
        NavigationSplitView {
            List(Pane.allCases, selection: $pane) { p in
                Label(p.title, systemImage: p.symbol).tag(p)
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 200, max: 240)
        } detail: {
            Group {
                switch pane ?? .overview {
                case .overview: OverviewPane(openSetup: openSetup)
                case .scrolling: ScrollingPane()
                case .acceleration: AccelerationPane()
                case .modeButton: ModeButtonPane()
                case .indicator: IndicatorPane()
                case .general: GeneralPane(openSetup: openSetup)
                }
            }
            .navigationTitle((pane ?? .overview).title)
        }
        .frame(minWidth: 760, minHeight: 560)
    }
}

/// Status in one line, shared by the panes and the menu.
func statusText(_ live: Live) -> (String, Color) {
    if !live.ready { return ("Needs setup", .orange) }
    if !live.connected { return ("Proteus not connected", .secondary) }
    return live.scrollMode ? ("\(Prefs.shared.stickAction.modeName) mode", .green) : ("Pointer mode", .blue)
}

struct OverviewPane: View {
    @ObservedObject var live = Live.shared
    @ObservedObject var prefs = Prefs.shared
    var openSetup: () -> Void

    var body: some View {
        let (status, color) = statusText(live)
        ScrollView {
            VStack(spacing: 28) {
                VStack(spacing: 12) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable().frame(width: 96, height: 96)
                    Text("Proteus Scroll").font(.largeTitle.weight(.semibold))
                    HStack(spacing: 8) {
                        Circle().fill(color).frame(width: 9, height: 9)
                        Text(status).font(.callout.weight(.medium))
                    }
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .glassEffect(.regular, in: .capsule)
                }

                HStack(spacing: 32) {
                    StickPreview(point: live.stick, deadZone: prefs.deadZone,
                                 threshold: prefs.boost ? prefs.boostThreshold : nil,
                                 active: live.scrollMode, size: 168)
                    VStack(alignment: .leading, spacing: 16) {
                        if prefs.stickAction == .volume {
                            Metric(title: "Volume speed", value: String(format: "%.0f", live.speed), unit: "%/s")
                        } else {
                            Metric(title: "Scroll speed", value: "\(Int(live.speed))", unit: "px/s")
                        }
                        Metric(title: "Hold boost", value: String(format: "%.1f", live.boost), unit: "×")
                        Text(live.connected ? "Push the stick to see how it responds. In scroll mode the page moves too."
                                            : "Connect the Proteus dongle in HID mode to see the stick here.")
                            .font(.callout).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: 260, alignment: .leading)
                }
                .padding(28)
                .frame(maxWidth: .infinity)
                .background(.fill.quinary, in: .rect(cornerRadius: 24))

                GlassEffectContainer(spacing: 12) {
                    HStack(spacing: 12) {
                        Button {
                            Engine.shared.scrollMode.toggle()
                        } label: {
                            Label(live.scrollMode ? "Switch to Pointer" : "Switch to \(prefs.stickAction.modeName)",
                                  systemImage: live.scrollMode ? "cursorarrow"
                                      : prefs.stickAction == .volume ? "speaker.wave.2" : "arrow.up.and.down")
                                .padding(.horizontal, 6)
                        }
                        .buttonStyle(.glassProminent)
                        if !live.ready {
                            Button("Finish Setup…", action: openSetup).buttonStyle(.glass)
                        }
                    }
                    .controlSize(.large)
                }
            }
            .padding(32)
            .frame(maxWidth: .infinity)
        }
    }
}

struct Metric: View {
    let title: String, value: String, unit: String
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption).foregroundStyle(.secondary).textCase(.uppercase)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value).font(.system(size: 30, weight: .semibold, design: .rounded)).monospacedDigit()
                    .contentTransition(.numericText())
                Text(unit).foregroundStyle(.secondary)
            }
        }
    }
}

struct ScrollingPane: View {
    @ObservedObject var prefs = Prefs.shared
    var body: some View {
        Form {
            Section {
                SliderRow(title: "Top speed", value: $prefs.topSpeed, range: 300...6000) { "\(Int($0)) px/s" }
                SliderRow(title: "Response curve", value: $prefs.curve, range: 1...3.5) {
                    $0 < 1.3 ? "Linear" : $0 < 2.3 ? String(format: "Gentle (%.1f)", $0) : String(format: "Precise (%.1f)", $0)
                }
                SliderRow(title: "Dead zone", value: $prefs.deadZone, range: 0...0.4) { "\(Int($0 * 100))%" }
            } header: {
                Text("Speed")
            } footer: {
                Text("The further you push the stick, the faster it scrolls. A higher curve keeps small pushes slow for fine control.")
            }
            Section("Direction") {
                Toggle("Scroll sideways too", isOn: $prefs.horizontal)
                Toggle("Lock to one direction at a time", isOn: $prefs.axisLock).disabled(!prefs.horizontal)
                Toggle("Reverse direction", isOn: $prefs.reverse)
            }
        }
        .formStyle(.grouped)
    }
}

struct AccelerationPane: View {
    @ObservedObject var prefs = Prefs.shared
    var body: some View {
        Form {
            Section {
                Toggle("Speed up while held at full tilt", isOn: $prefs.boost)
            } footer: {
                Text("Keep the stick pushed to the edge and scrolling keeps getting faster, up to the top boost. Ease off and it drops back.")
            }
            Section {
                SliderRow(title: "Counts as full tilt from", value: $prefs.boostThreshold, range: 0.5...1) { "\(Int($0 * 100))%" }
                SliderRow(title: "Time to top boost", value: $prefs.boostRamp, range: 0.3...5) { String(format: "%.1f s", $0) }
                SliderRow(title: "Top boost", value: $prefs.maxBoost, range: 1.5...10) { String(format: "%.1f×", $0) }
            }
            .disabled(!prefs.boost)
        }
        .formStyle(.grouped)
    }
}

struct ModeButtonPane: View {
    @ObservedObject var prefs = Prefs.shared
    var body: some View {
        Form {
            Section {
                Picker("The stick controls", selection: $prefs.stickAction) {
                    ForEach(StickAction.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.radioGroup)
                if prefs.stickAction == .volume {
                    SliderRow(title: "Volume speed at full tilt", value: $prefs.volumeRate, range: 5...150) {
                        "\(Int($0))% per second"
                    }
                }
            } header: {
                Text("While the mode is on")
            } footer: {
                Text(prefs.stickAction == .volume
                     ? "Push up for louder and down for quieter. The further you push, the faster it changes; the response curve and hold-to-accelerate settings apply."
                     : "The stick scrolls whatever is under the pointer.")
            }
            Section {
                Picker("The mode button sends", selection: $prefs.toggleKey) {
                    ForEach(ToggleKey.allCases) { Text($0.title).tag($0) }
                }
                Picker("Behavior", selection: $prefs.behavior) {
                    Text("Press to switch").tag(ButtonBehavior.toggle)
                    Text("Hold to scroll").tag(ButtonBehavior.hold)
                }
                .pickerStyle(.segmented)
            } footer: {
                Text("Set the same key for the mode button in the Proteus app. Only the Proteus's key is used; the same key on your keyboard still types.")
            }
        }
        .formStyle(.grouped)
    }
}

struct IndicatorPane: View {
    @ObservedObject var prefs = Prefs.shared
    @ObservedObject var live = Live.shared
    var body: some View {
        Form {
            Section {
                Picker("Show the mode with", selection: $prefs.indicator) {
                    ForEach(Indicator.allCases) { option in
                        Text(option.title).tag(option)
                            .disabled(option == .aurora && Aurora.path == nil)
                    }
                }
                .pickerStyle(.radioGroup)
                if prefs.indicator == .hud || (prefs.indicator != .iconOnly && Aurora.path == nil) {
                    Picker("Pop-up position", selection: $prefs.hudPlace) {
                        Text("Next to the pointer").tag(HUDPlace.pointer)
                        Text("Bottom of the screen").tag(HUDPlace.bottom)
                    }
                }
                HStack {
                    Text("Try it")
                    Spacer()
                    Button("Preview") { Feedback.modeChanged(scroll: !live.scrollMode) }.buttonStyle(.glass)
                }
            } header: {
                Text("On screen")
            } footer: {
                Text("The menu bar icon always shows the mode: a stick for pointer, arrows for scroll. Aurora Glass is at auroraglass.app.")
            }
            Section {
                Toggle("Play a sound when the mode changes", isOn: $prefs.sound)
                if prefs.sound {
                    SoundPicker(title: "Switching to scroll", selection: $prefs.soundScroll, volume: prefs.soundVolume)
                    SoundPicker(title: "Switching to pointer", selection: $prefs.soundPointer, volume: prefs.soundVolume)
                    SliderRow(title: "Volume", value: $prefs.soundVolume, range: 0.05...1) { "\(Int($0 * 100))%" }
                }
            } header: {
                Text("Sound")
            } footer: {
                Text("Off by default. Pick any of the Mac's alert sounds; to add your own, put them in ~/Library/Sounds.")
            }
        }
        .formStyle(.grouped)
    }
}

struct GeneralPane: View {
    @ObservedObject var prefs = Prefs.shared
    @ObservedObject var live = Live.shared
    var openSetup: () -> Void
    @State private var openAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        Form {
            Section {
                Toggle("Open at login", isOn: $openAtLogin)
                    .onChange(of: openAtLogin) { _, on in
                        if on { try? SMAppService.mainApp.register() } else { try? SMAppService.mainApp.unregister() }
                    }
            }
            Section {
                CheckRow(title: "Input Monitoring", ok: live.inputMonitoring && live.hidOpen)
                CheckRow(title: "Accessibility", ok: live.accessibility && live.tapOn)
                CheckRow(title: "Proteus connected", ok: live.connected)
                HStack {
                    Spacer()
                    Button("Setup & Permissions…", action: openSetup).buttonStyle(.glass)
                }
            } header: {
                Text("Setup")
            }
            Section {
                LabeledContent("Full tilt", value: "\(Int(prefs.stickMax)) per report")
                HStack {
                    Text("Learned automatically. If the stick never reaches the edge of the preview, reset and push it all the way once.")
                        .font(.callout).foregroundStyle(.secondary)
                    Spacer()
                    Button("Reset") { prefs.stickMax = 1 }
                }
            } header: {
                Text("Stick range")
            }
            Section {
                HStack {
                    Text("Put every setting except the stick range back to how it started.")
                        .font(.callout).foregroundStyle(.secondary)
                    Spacer()
                    Button("Restore Defaults") { prefs.reset() }
                }
            }
            Section("About") {
                LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–")
                LabeledContent("Made by", value: "Joshua Gourneau")
                LabeledContent("Source") {
                    Link("github.com/gourneau/proteus-mac", destination: URL(string: "https://github.com/gourneau/proteus-mac")!)
                }
                LabeledContent("License", value: "Apache 2.0")
            }
        }
        .formStyle(.grouped)
    }
}

/// Pick a sound; choosing one plays it, and the speaker button plays it again.
struct SoundPicker: View {
    let title: String
    @Binding var selection: String
    let volume: Double
    private let names = Sounds.names

    var body: some View {
        HStack {
            Picker(title, selection: $selection) {
                ForEach(names, id: \.self) { Text($0).tag($0) }
                if !names.contains(selection) { Text(selection).tag(selection) }
            }
            .onChange(of: selection) { _, name in Sounds.play(name, volume: volume) }
            Button {
                Sounds.play(selection, volume: volume)
            } label: {
                Image(systemName: "speaker.wave.2.fill")
            }
            .buttonStyle(.borderless)
            .help("Play \(selection)")
        }
    }
}

struct CheckRow: View {
    let title: String, ok: Bool
    var body: some View {
        LabeledContent(title) {
            Label(ok ? "Done" : "Not yet", systemImage: ok ? "checkmark.circle.fill" : "circle.dashed")
                .foregroundStyle(ok ? .green : .secondary)
        }
    }
}

struct SliderRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let format: (Double) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text(format(value)).monospacedDigit().foregroundStyle(.secondary)
            }
            Slider(value: $value, in: range).labelsHidden()
        }
        .padding(.vertical, 2)
    }
}

/// The stick from above: its position, the dead zone and the full-tilt ring.
struct StickPreview: View {
    var point: CGPoint
    var deadZone: Double
    var threshold: Double?
    var active: Bool
    var size: CGFloat = 112

    var body: some View {
        let puck = size * 0.2
        ZStack {
            Circle().fill(.fill.tertiary)
            Circle().strokeBorder(.separator, lineWidth: 1)
            Circle().fill(.fill.secondary).frame(width: size * deadZone, height: size * deadZone)
            if let threshold {
                Circle().stroke(Color.orange.opacity(0.8), style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                    .frame(width: size * threshold, height: size * threshold)
            }
            Circle()
                .fill(active ? AnyShapeStyle(Color.accentColor.gradient) : AnyShapeStyle(Color.gray.gradient))
                .frame(width: puck, height: puck)
                .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
                .offset(x: point.x * (size - puck) / 2, y: point.y * (size - puck) / 2)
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
        let allDone = live.ready && live.connected
        ScrollView {
        VStack(spacing: 22) {
            VStack(spacing: 8) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 80, height: 80)
                Text("Set Up Proteus Scroll").font(.title.weight(.semibold))
                Text("Three steps. Each one checks itself off as you go.")
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 8)

            VStack(spacing: 12) {
                Step(number: 1, done: live.inputMonitoring && live.hidOpen, title: "Allow Input Monitoring",
                     detail: "Lets Proteus Scroll read the Proteus's stick and buttons, so it can tell them apart from your keyboard and trackpad. It only listens to the Proteus, and never records or sends anything.") {
                    if live.inputMonitoring && !live.hidOpen {
                        Text("Allowed. macOS needs the app to restart to finish.").font(.callout)
                        Button("Restart Proteus Scroll") { AppDelegate.relaunch() }.buttonStyle(.glassProminent)
                    } else {
                        Button("Open Input Monitoring Settings") {
                            IOHIDRequestAccess(kIOHIDRequestTypeListenEvent)
                            openPrivacy("Privacy_ListenEvent")
                        }
                        .buttonStyle(.glassProminent)
                        Text("Turn on Proteus Scroll in the list.").font(.callout).foregroundStyle(.secondary)
                    }
                }

                Step(number: 2, done: live.accessibility && live.tapOn, title: "Allow Accessibility",
                     detail: "Lets Proteus Scroll turn the stick's movement into scrolling, and stop the mode button from typing.") {
                    Button("Open Accessibility Settings") {
                        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
                        openPrivacy("Privacy_Accessibility")
                    }
                    .buttonStyle(.glassProminent)
                    Text("Turn on Proteus Scroll in the list. If it isn't there, click + and choose it from Applications.")
                        .font(.callout).foregroundStyle(.secondary)
                }

                Step(number: 3, done: live.connected, title: "Connect the Proteus in HID mode",
                     detail: "In the Proteus app, switch to HID mode, set the stick to mouse and the mode button to \(prefs.toggleKey.title). Configure it over the charger cable; use it through the dongle.") {
                    Button("Open the Proteus App") {
                        NSWorkspace.shared.open(URL(string: "https://proteusapp.byowave.com/proteus")!)
                    }
                    .buttonStyle(.glass)
                    Text("Using Karabiner-Elements too? Turn off “Modify events” for the Proteus in Karabiner → Devices, or it hides the Proteus from this app.")
                        .font(.callout).foregroundStyle(.secondary)
                }
            }

            if allDone {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.seal.fill").foregroundStyle(.green).font(.title2)
                    Text("All set. Press the mode button to try it. Now in \(live.scrollMode ? "scroll" : "pointer") mode.")
                }
                .padding(.horizontal, 18).padding(.vertical, 12)
                .glassEffect(.regular.tint(.green.opacity(0.25)), in: .capsule)
            }

            HStack {
                Spacer()
                Button(allDone ? "Done" : "Close", action: close)
                    .buttonStyle(.glassProminent)
                    .controlSize(.large)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(28)
        }
        .frame(width: 580)
        .frame(minHeight: 360, idealHeight: 740)
        .animation(.smooth, value: live.ready)
        .animation(.smooth, value: live.connected)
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
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle().fill(done ? AnyShapeStyle(Color.green.gradient) : AnyShapeStyle(.fill.secondary))
                    .frame(width: 30, height: 30)
                if done {
                    Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                } else {
                    Text("\(number)").font(.system(size: 14, weight: .semibold, design: .rounded))
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.headline)
                Text(detail).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                if !done { actions }
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(.fill.quinary, in: .rect(cornerRadius: 18))
        .opacity(done ? 0.75 : 1)
    }
}
