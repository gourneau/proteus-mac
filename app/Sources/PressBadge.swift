// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 Joshua Gourneau
//
// The button you just pressed, popping up next to the pointer (where the scroll
// badge sits) and staying while you hold it. Xbox-coloured A/B/X/Y, or black and
// white like the menu bar. In training mode it also says what the press did, to help
// you learn your layout. Settings → Indicator → Button presses.

import AppKit
import SwiftUI

final class PressBadge {
    static let shared = PressBadge()

    final class Model: ObservableObject {
        @Published var trigger: Trigger?
        @Published var result = ""
        @Published var mapped = true
        @Published var held = false
        @Published var shown = false
        @Published var seq = 0   // every press pops, even the same button again
    }

    private let model = Model()
    private var panel: NSPanel?
    private var hideWork: DispatchWorkItem?
    private var follow: Timer?   // keeps it by the pointer while it shows
    private let size = NSSize(width: 320, height: 44)

    func pressed(_ trigger: Trigger, result: String, mapped: Bool) {
        let prefs = Prefs.shared
        guard prefs.showPresses || prefs.training else { return }
        hideWork?.cancel()
        model.trigger = trigger
        model.result = result
        model.mapped = mapped
        model.held = true
        model.seq += 1
        let panel = self.panel ?? makePanel()
        self.panel = panel
        moveToPointer()
        panel.orderFrontRegardless()   // over the scroll badge while it shows
        withAnimation(.spring(duration: 0.32, bounce: 0.45)) { model.shown = true }
        if follow == nil {
            let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in self?.moveToPointer() }
            RunLoop.main.add(timer, forMode: .common)
            follow = timer
        }
    }

    /// The button's centre lands where the scroll badge's does: just below and right
    /// of the pointer's tip, wherever the pointer is now.
    private func moveToPointer() {
        guard let panel, let here = CGEvent(source: nil)?.location else { return }
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        let tip = NSPoint(x: here.x + 6, y: primaryHeight - here.y - 6)
        let origin = NSPoint(x: (tip.x - 6).rounded(), y: (tip.y - 11 - size.height / 2).rounded())
        if panel.frame.origin != origin { panel.setFrameOrigin(origin) }
    }

    func released(_ trigger: Trigger) {
        guard model.trigger == trigger, model.held else { return }
        model.held = false
        scheduleHide(after: Prefs.shared.training ? 1.4 : 0.6)
    }

    /// For Settings: a pretend press of A, held for a moment.
    func preview() {
        let a = Trigger(gip: .a)
        let showing = (Prefs.shared.showPresses, Prefs.shared.training)
        if !showing.0 && !showing.1 { return }
        pressed(a, result: "Left click", mapped: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.released(a) }
    }

    private func scheduleHide(after delay: Double) {
        hideWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self, !self.model.held else { return }
            withAnimation(.easeOut(duration: 0.22)) { self.model.shown = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                guard !self.model.shown else { return }
                self.panel?.orderOut(nil)
                self.follow?.invalidate()
                self.follow = nil
            }
        }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func makePanel() -> NSPanel {
        let p = NSPanel(contentRect: NSRect(origin: .zero, size: size),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        p.level = .screenSaver
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.ignoresMouseEvents = true
        p.hidesOnDeactivate = false
        p.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        let host = NSHostingView(rootView: PressBadgeView(model: model))
        host.sizingOptions = []
        host.frame = NSRect(origin: .zero, size: size)
        p.contentView = host
        return p
    }
}

struct PressBadgeView: View {
    @ObservedObject var model: PressBadge.Model
    @ObservedObject var prefs = Prefs.shared

    var body: some View {
        HStack(spacing: 6) {
            if let trigger = model.trigger {
                ButtonCap(trigger: trigger, lit: false, mono: !prefs.pressColors)
                if prefs.training {
                    Text(model.result)
                        .font(.system(.callout, design: .rounded).weight(.semibold))
                        .foregroundStyle(model.mapped ? .primary : .secondary)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.trailing, 6)
                }
            }
        }
        .padding(3)
        .glassEffect(.regular, in: .capsule)
        .keyframeAnimator(initialValue: 1.0, trigger: model.seq) { content, scale in
            content.scaleEffect(scale, anchor: .leading)
        } keyframes: { _ in
            SpringKeyframe(1.14, duration: 0.11)
            SpringKeyframe(1.0, duration: 0.22)
        }
        .scaleEffect(model.shown ? (model.held ? 0.97 : 1) : 0.3, anchor: .leading)
        .opacity(model.shown ? 1 : 0)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}
