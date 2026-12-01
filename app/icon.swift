// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 Joshua Gourneau
//
// Draws the app icon at 1024×1024: a thumbstick on a rounded block, with scroll
// arrows, on an aurora gradient.   swift icon.swift out.png

import AppKit

let out = CommandLine.arguments[1]
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: a)
}
func circle(_ r: CGFloat, at c: NSPoint = NSPoint(x: 512, y: 512)) -> NSBezierPath {
    NSBezierPath(ovalIn: NSRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
}
func withShadow(_ color: NSColor, blur: CGFloat, dy: CGFloat, _ draw: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    let s = NSShadow()
    s.shadowColor = color; s.shadowBlurRadius = blur; s.shadowOffset = NSSize(width: 0, height: dy)
    s.set()
    draw()
    NSGraphicsContext.restoreGraphicsState()
}

// Background: macOS icon body (824 pt square, continuous-ish corners) with drop shadow.
let body = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 186, yRadius: 186)
withShadow(rgb(0, 0, 0, 0.35), blur: 28, dy: -12) { rgb(20, 16, 60).setFill(); body.fill() }
NSGradient(colors: [rgb(24, 18, 72), rgb(88, 52, 178), rgb(18, 150, 168)],
           atLocations: [0, 0.55, 1], colorSpace: .sRGB)!.draw(in: body, angle: -60)
// Soft aurora glow across the top.
NSGraphicsContext.saveGraphicsState()
body.addClip()
NSGradient(colors: [rgb(140, 255, 220, 0.32), rgb(140, 255, 220, 0)])!
    .draw(fromCenter: NSPoint(x: 280, y: 900), radius: 0, toCenter: NSPoint(x: 280, y: 900), radius: 520, options: [])
NSGraphicsContext.restoreGraphicsState()

// The block: a rounded cube face.
let block = NSBezierPath(roundedRect: NSRect(x: 252, y: 252, width: 520, height: 520), xRadius: 128, yRadius: 128)
withShadow(rgb(0, 0, 0, 0.30), blur: 30, dy: -14) { rgb(255, 255, 255, 0.16).setFill(); block.fill() }
NSGradient(colors: [rgb(255, 255, 255, 0.20), rgb(255, 255, 255, 0.06)])!.draw(in: block, angle: -90)
rgb(255, 255, 255, 0.45).setStroke(); block.lineWidth = 5; block.stroke()

// The stick: a well, then a cap with a grip ring.
rgb(10, 8, 40, 0.35).setFill(); circle(126).fill()
withShadow(rgb(0, 0, 0, 0.45), blur: 22, dy: -10) {
    NSGradient(colors: [rgb(255, 255, 255), rgb(214, 220, 255)])!.draw(in: circle(86), angle: -90)
}
let grip = circle(56); grip.lineWidth = 6; rgb(160, 168, 230).setStroke(); grip.stroke()

// Scroll arrows above and below the stick.
let arrows = NSBezierPath()
arrows.lineWidth = 30; arrows.lineCapStyle = .round; arrows.lineJoinStyle = .round
arrows.move(to: NSPoint(x: 456, y: 668)); arrows.line(to: NSPoint(x: 512, y: 720)); arrows.line(to: NSPoint(x: 568, y: 668))
arrows.move(to: NSPoint(x: 456, y: 356)); arrows.line(to: NSPoint(x: 512, y: 304)); arrows.line(to: NSPoint(x: 568, y: 356))
rgb(255, 255, 255, 0.95).setStroke(); arrows.stroke()

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
