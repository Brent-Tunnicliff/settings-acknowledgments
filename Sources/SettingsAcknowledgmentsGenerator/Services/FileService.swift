// Copyright © 2026 Brent Tunnicliff <brent@tunnicliff.dev>

import Foundation

protocol FileService: Sendable {
    var derivedData: URL { get }
    func contents(at url: URL) async throws -> Data
    func contentsIfExist(at url: URL) async throws -> Data?
    func contentsOfDirectory(
        at url: URL,
        includingPropertiesForKeys keys: [URLResourceKey]?,
        options mask: FileManager.DirectoryEnumerationOptions
    ) async throws -> [URL]
}

/// Sendable wrapper of Foundation.FileManager.
actor DefaultFileService: FileService {
    let derivedData: URL

    private let fileManager: FileManager

    init(
        customDerivedDataPath: String?,
        fileManager: FileManager = .default
    ) {
        self.fileManager = fileManager

        // If a custom path has not been provided, then fallback to the default path.
        if let customDerivedDataPath {
            self.derivedData = URL(filePath: customDerivedDataPath)
        } else {
            self.derivedData = fileManager.homeDirectoryForCurrentUser
                .appending(path: "Library", directoryHint: .isDirectory)
                .appending(path: "Developer", directoryHint: .isDirectory)
                .appending(path: "Xcode", directoryHint: .isDirectory)
                .appending(path: "DerivedData", directoryHint: .isDirectory)
        }
    }

    func contents(at url: URL) throws -> Data {
        guard let data = try contentsIfExist(at: url) else {
            throw GeneratorError(
                description: "Unable to get contents of file at path '\(url.filePath)'."
            )
        }

        return data
    }

    func contentsIfExist(at url: URL) throws -> Data? {
        guard url.isFileURL else {
            throw GeneratorError(
                description: "'\(url.absoluteString)' is not a file url."
            )
        }

        return fileManager.contents(atPath: url.filePath)
    }

    func contentsOfDirectory(
        at url: URL,
        includingPropertiesForKeys keys: [URLResourceKey]?,
        options mask: FileManager.DirectoryEnumerationOptions
    ) throws -> [URL] {
        try fileManager.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: keys,
            options: mask
        )
    }
}

extension URL {
    fileprivate var filePath: String {
        path(percentEncoded: false)
    }
}
