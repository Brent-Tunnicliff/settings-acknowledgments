// Copyright © 2026 Brent Tunnicliff <brent@tunnicliff.dev>

import Foundation

protocol FileService: Sendable {
    var derivedData: URL { get }
    func contents(at url: URL) async throws(GeneratorError) -> Data
    func contentsIfExist(at url: URL) async throws(GeneratorError) -> Data?
    func contentsOfDirectory(
        at url: URL,
        includingPropertiesForKeys keys: [URLResourceKey]?,
        options mask: FileManager.DirectoryEnumerationOptions
    ) async throws(GeneratorError) -> [URL]
    func removeItem(at url: URL) async throws(GeneratorError)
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

    func contents(at url: URL) throws(GeneratorError) -> Data {
        guard let data = try contentsIfExist(at: url) else {
            throw GeneratorError(
                description: "Unable to get contents of file at path '\(url.filePath)'"
            )
        }

        return data
    }

    func contentsIfExist(at url: URL) throws(GeneratorError) -> Data? {
        try checkIfFile(url: url)
        return fileManager.contents(atPath: url.filePath)
    }

    func contentsOfDirectory(
        at url: URL,
        includingPropertiesForKeys keys: [URLResourceKey]?,
        options mask: FileManager.DirectoryEnumerationOptions
    ) throws(GeneratorError) -> [URL] {
        do {
            return try fileManager.contentsOfDirectory(
                at: url,
                includingPropertiesForKeys: keys,
                options: mask
            )
        } catch {
            throw GeneratorError(
                message: "Failed to get contents of directory '\(url.absoluteString)'",
                cause: error
            )
        }
    }

    func removeItem(at url: URL) throws(GeneratorError) {
        try checkIfFile(url: url)

        do {
            try fileManager.removeItem(at: url)
        } catch {
            throw GeneratorError(
                message: "Failed to remove file '\(url.absoluteString)'",
                cause: error
            )
        }
    }

    private func checkIfFile(url: URL) throws(GeneratorError) {
        if !url.isFileURL {
            throw GeneratorError(
                description: "'\(url.absoluteString)' is not a file url."
            )
        }
    }
}

extension URL {
    fileprivate var filePath: String {
        path(percentEncoded: false)
    }
}
