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

    struct Release { let version: String; let page: URL; let zip: URL? }

    /// Calls back on the main thread: the newer release, nil if up to date, or an error.
    static func check(_ done: @escaping (Result<Release?, Error>) -> Void) {
        var request = URLRequest(url: api, timeoutInterval: 15)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("ProteusScroll", forHTTPHeaderField: "User-Agent")
        URLSession.shared.dataTask(with: request) { data, _, error in
            let result: Result<Release?, Error>
            if let error {
                result = .failure(error)
            } else if let data,
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let tag = json["tag_name"] as? String {
                let version = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
                let page = (json["html_url"] as? String).flatMap(URL.init(string:)) ?? releasesPage
                let zip = (json["assets"] as? [[String: Any]])?
                    .first { ($0["name"] as? String)?.hasSuffix(".zip") == true }
                    .flatMap { ($0["browser_download_url"] as? String).flatMap(URL.init(string:)) }
                result = .success(isNewer(version, than: current) ? Release(version: version, page: page, zip: zip) : nil)
            } else {
                result = .failure(URLError(.cannotParseResponse))
            }
            DispatchQueue.main.async { done(result) }
        }.resume()
    }

    /// Download the release's zip into Downloads; calls back on the main thread with its file.
    static func download(_ release: Release, _ done: @escaping (Result<URL, Error>) -> Void) {
        guard let zip = release.zip else { done(.failure(URLError(.fileDoesNotExist))); return }
        var request = URLRequest(url: zip, timeoutInterval: 120)
        request.setValue("ProteusScroll", forHTTPHeaderField: "User-Agent")
        URLSession.shared.downloadTask(with: request) { temp, response, error in
            let result: Result<URL, Error>
            if let error { result = .failure(error) }
            else if let temp, (response as? HTTPURLResponse)?.statusCode == 200 {
                let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0]
                let dest = downloads.appendingPathComponent("ProteusScroll-\(release.version).zip")
                do {
                    try? FileManager.default.removeItem(at: dest)
                    try FileManager.default.moveItem(at: temp, to: dest)
                    result = .success(dest)
                } catch { result = .failure(error) }
            } else { result = .failure(URLError(.badServerResponse)) }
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
