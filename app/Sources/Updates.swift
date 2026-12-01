// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 Joshua Gourneau
//
// Checks GitHub for a newer release. Reads only the public "latest release" page;
// sends nothing about you or your Mac.

import Foundation

enum Updates {
    static let releasesPage = URL(string: "https://github.com/gourneau/proteus-mac/releases/latest")!
    private static let api = URL(string: "https://api.github.com/repos/gourneau/proteus-mac/releases/latest")!

    static var current: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    /// Calls back on the main thread: the newer version and its page, nil if up to date,
    /// or an error message.
    static func check(_ done: @escaping (Result<(version: String, page: URL)?, Error>) -> Void) {
        var request = URLRequest(url: api, timeoutInterval: 15)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("ProteusScroll", forHTTPHeaderField: "User-Agent")
        URLSession.shared.dataTask(with: request) { data, _, error in
            let result: Result<(version: String, page: URL)?, Error>
            if let error {
                result = .failure(error)
            } else if let data,
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let tag = json["tag_name"] as? String {
                let version = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
                let page = (json["html_url"] as? String).flatMap(URL.init(string:)) ?? releasesPage
                result = .success(isNewer(version, than: current) ? (version, page) : nil)
            } else {
                result = .failure(URLError(.cannotParseResponse))
            }
            DispatchQueue.main.async { done(result) }
        }.resume()
    }

    /// "1.10.0" is newer than "1.9.2".
    static func isNewer(_ a: String, than b: String) -> Bool {
        let x = a.split(separator: ".").map { Int($0) ?? 0 }, y = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(x.count, y.count) {
            let p = i < x.count ? x[i] : 0, q = i < y.count ? y[i] : 0
            if p != q { return p > q }
        }
        return false
    }
}
