// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Joshua Gourneau
//
// How a mode change is shown: menu bar icons, the pop-up badge, Aurora Glass, a sound.

import AppKit

enum MenuIcon {
    /// A thumbstick seen from above: a ring with a cap (pointer mode), or a ring with
    /// up and down chevrons (scroll mode). The ring is dashed while not ready.
    static func image(scroll: Bool, ready: Bool) -> NSImage {
        let img = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.set()
            let ring = NSBezierPath(ovalIn: NSRect(x: 1.75, y: 1.75, width: 14.5, height: 14.5))
            ring.lineWidth = 1.5
            if !ready { ring.setLineDash([2.2, 1.8], count: 2, phase: 0) }
            ring.stroke()
            if scroll {
                let p = NSBezierPath()
                p.lineWidth = 1.7; p.lineCapStyle = .round; p.lineJoinStyle = .round
                p.move(to: NSPoint(x: 5.8, y: 10.4)); p.line(to: NSPoint(x: 9, y: 13.4)); p.line(to: NSPoint(x: 12.2, y: 10.4))
                p.move(to: NSPoint(x: 5.8, y: 7.6)); p.line(to: NSPoint(x: 9, y: 4.6)); p.line(to: NSPoint(x: 12.2, y: 7.6))
                p.stroke()
            } else {
                NSBezierPath(ovalIn: NSRect(x: 5.25, y: 5.25, width: 7.5, height: 7.5)).fill()
            }
            return true
        }
        img.isTemplate = true
        img.accessibilityDescription = scroll ? "Proteus Scroll: scroll mode" : "Proteus Scroll: pointer mode"
        return img
    }
}

enum Aurora {
    static let paths = [
        "/Applications/AuroraGlass.app/Contents/MacOS/aurora",
        NSHomeDirectory() + "/Applications/AuroraGlass.app/Contents/MacOS/aurora",
        NSHomeDirectory() + "/.local/bin/aurora",
        "/opt/homebrew/bin/aurora",
        "/usr/local/bin/aurora",
    ]
    static var path: String? { paths.first { FileManager.default.isExecutableFile(atPath: $0) } }

    static func say(_ text: String) -> Bool {
        guard let path else { return false }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = ["say", text, "--visor", "--for", "1"]
        return (try? p.run()) != nil
    }
}

/// A small badge that appears for a moment and fades, like the volume HUD but tiny.
final class HUD {
    static let shared = HUD()
    private var panel: NSPanel?
    private var hideWork: DispatchWorkItem?

    func show(scroll: Bool, place: HUDPlace) {
        let panel = self.panel ?? makePanel()
        self.panel = panel
        let host = panel.contentView!
        host.subviews.forEach { $0.removeFromSuperview() }

        let icon = NSImageView(image: MenuIcon.image(scroll: scroll, ready: true))
        icon.contentTintColor = .labelColor
        icon.symbolConfiguration = nil
        let label = NSTextField(labelWithString: scroll ? "Scroll" : "Pointer")
        label.font = .systemFont(ofSize: 14, weight: .semibold)
        let stack = NSStackView(views: [icon, label])
        stack.spacing = 7
        stack.edgeInsets = NSEdgeInsets(top: 8, left: 12, bottom: 8, right: 14)
        stack.translatesAutoresizingMaskIntoConstraints = false
        host.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: host.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: host.trailingAnchor),
            stack.topAnchor.constraint(equalTo: host.topAnchor),
            stack.bottomAnchor.constraint(equalTo: host.bottomAnchor),
        ])
        let size = stack.fittingSize
        panel.setContentSize(size)
        panel.setFrameOrigin(origin(for: size, place: place))

        hideWork?.cancel()
        panel.alphaValue = 1
        panel.orderFrontRegardless()
        let work = DispatchWorkItem { [weak panel] in
            NSAnimationContext.runAnimationGroup({ $0.duration = 0.25; panel?.animator().alphaValue = 0 },
                                                 completionHandler: { panel?.orderOut(nil) })
        }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8, execute: work)
    }

    private func origin(for size: NSSize, place: HUDPlace) -> NSPoint {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main!
        let f = screen.visibleFrame
        var p: NSPoint
        switch place {
        case .pointer: p = NSPoint(x: mouse.x + 18, y: mouse.y - size.height - 18)
        case .bottom: p = NSPoint(x: f.midX - size.width / 2, y: f.minY + 80)
        }
        p.x = min(max(p.x, f.minX + 8), f.maxX - size.width - 8)
        p.y = min(max(p.y, f.minY + 8), f.maxY - size.height - 8)
        return p
    }

    private func makePanel() -> NSPanel {
        let p = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: true)
        p.level = .statusBar
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.ignoresMouseEvents = true
        p.collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle, .fullScreenAuxiliary]
        let blur = NSVisualEffectView()
        blur.material = .hudWindow
        blur.state = .active
        blur.wantsLayer = true
        blur.layer?.cornerRadius = 12
        blur.layer?.masksToBounds = true
        p.contentView = blur
        return p
    }
}

enum Feedback {
    static func modeChanged(scroll: Bool) {
        let prefs = Prefs.shared
        if prefs.sound { NSSound(named: scroll ? "Tink" : "Pop")?.play() }
        switch prefs.indicator {
        case .iconOnly: break
        case .hud: HUD.shared.show(scroll: scroll, place: prefs.hudPlace)
        case .aurora, .automatic:
            if !Aurora.say(scroll ? "↕ SCROLL" : "MOUSE") { HUD.shared.show(scroll: scroll, place: prefs.hudPlace) }
        }
    }
}
