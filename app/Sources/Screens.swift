// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 Joshua Gourneau
//
// Multi-display helpers. Everything we show goes on the display the pointer is
// on, and stays on a real screen when displays are added, removed or rearranged.

import AppKit

enum Screens {
    /// The display under the pointer. The seam between two displays and the far
    /// edges count too, and if the pointer is somehow off every screen we use the
    /// nearest one. Nil only while macOS has no displays at all (lid closed, say).
    static func underPointer() -> NSScreen? {
        let p = NSEvent.mouseLocation
        let screens = NSScreen.screens
        if let s = screens.first(where: { $0.frame.contains(p) }) { return s }
        if let s = screens.first(where: { $0.frame.insetBy(dx: -1, dy: -1).contains(p) }) { return s }
        return screens.min { distance(p, $0.frame) < distance(p, $1.frame) }
    }

    /// Center a window on a display (slightly above the middle, like macOS does),
    /// no bigger than that display's usable area.
    static func center(_ w: NSWindow, on screen: NSScreen?) {
        guard let vf = (screen ?? NSScreen.main)?.visibleFrame else { return }
        var f = w.frame
        f.size.width = min(f.width, vf.width)
        f.size.height = min(f.height, vf.height)
        f.origin = NSPoint(x: vf.midX - f.width / 2, y: min(vf.maxY - f.height, vf.midY - f.height / 2 + vf.height * 0.06))
        w.setFrame(f, display: w.isVisible)
    }

    /// Pull a window fully onto the display it's mostly on. If it's on no display
    /// (its display was unplugged), move it to the one under the pointer.
    static func keepOnScreen(_ w: NSWindow) {
        guard let screen = w.screen else { center(w, on: underPointer()); return }
        let vf = screen.visibleFrame
        var f = w.frame
        f.size.width = min(f.width, vf.width)
        f.size.height = min(f.height, vf.height)
        f.origin.x = min(max(f.minX, vf.minX), vf.maxX - f.width)
        f.origin.y = min(max(f.minY, vf.minY), vf.maxY - f.height)
        if f != w.frame { w.setFrame(f, display: w.isVisible) }
    }

    /// Place something of `size` near `point`, kept inside `screen`'s usable area.
    static func clamp(_ origin: NSPoint, size: NSSize, in vf: NSRect, margin: CGFloat = 8) -> NSPoint {
        NSPoint(x: min(max(origin.x, vf.minX + margin), vf.maxX - size.width - margin),
                y: min(max(origin.y, vf.minY + margin), vf.maxY - size.height - margin))
    }

    /// Keep a pointer position (global display coordinates, top left origin) on a
    /// display. Off every display, it slides along the edge of the one it came from.
    static func clampToDisplays(_ p: CGPoint, from: CGPoint) -> CGPoint {
        var count: UInt32 = 0
        guard CGGetActiveDisplayList(0, nil, &count) == .success, count > 0 else { return p }
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetActiveDisplayList(count, &ids, &count) == .success else { return p }
        let rects = ids.prefix(Int(count)).map { CGDisplayBounds($0) }
        if rects.contains(where: { $0.contains(p) }) { return p }
        guard let r = rects.first(where: { $0.contains(from) })
                ?? rects.min(by: { distance(from, $0) < distance(from, $1) }) else { return p }
        return CGPoint(x: min(max(p.x, r.minX), r.maxX - 1), y: min(max(p.y, r.minY), r.maxY - 1))
    }

    private static func distance(_ p: NSPoint, _ r: NSRect) -> CGFloat {
        let dx = max(r.minX - p.x, 0, p.x - r.maxX), dy = max(r.minY - p.y, 0, p.y - r.maxY)
        return (dx * dx + dy * dy).squareRoot()
    }
}
