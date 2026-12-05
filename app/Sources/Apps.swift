// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 Joshua Gourneau
//
// Apps, by bundle id, for per-app remaps and "Turn off in these apps". Knowing which
// app is in front needs no permission: NSWorkspace tells any app.

import AppKit
import UniformTypeIdentifiers

enum Apps {
    private static var names: [String: String] = [:]

    static func url(_ id: String) -> URL? { NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) }

    /// The app's name as Finder shows it, or its bundle id if it isn't installed.
    static func name(_ id: String) -> String {
        if let n = names[id] { return n }
        let n = NSRunningApplication.runningApplications(withBundleIdentifier: id).first?.localizedName
            ?? url(id).map { FileManager.default.displayName(atPath: $0.path).replacingOccurrences(of: ".app", with: "") }
            ?? id
        names[id] = n
        return n
    }

    static func icon(_ id: String) -> NSImage {
        let image = url(id).map { NSWorkspace.shared.icon(forFile: $0.path) }
            ?? NSImage(systemSymbolName: "app.dashed", accessibilityDescription: nil) ?? NSImage()
        image.size = NSSize(width: 16, height: 16)   // menu-sized
        return image
    }

    /// Apps with windows that are running now, by name, leaving out this one.
    static func running() -> [String] {
        let ids = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap(\.bundleIdentifier)
            .filter { $0 != Bundle.main.bundleIdentifier }
        return Array(Set(ids)).sorted { name($0).localizedStandardCompare(name($1)) == .orderedAscending }
    }

    /// Pick any app in a Finder panel.
    static func choose() -> String? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.prompt = "Choose"
        NSApp.activate()
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        return Bundle(url: url)?.bundleIdentifier
    }
}
