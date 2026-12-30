// Copyright © 2026 Brent Tunnicliff <brent@tunnicliff.dev>

import Foundation
import SettingsAcknowledgments

protocol OutputService: Sendable {
    @concurrent
    func writeSettingsBundle(for acknowledgments: [Acknowledgment], at url: URL) async throws(GeneratorError) -> [URL]

    @concurrent
    func writeJson(for acknowledgments: [Acknowledgment], at url: URL) async throws(GeneratorError) -> URL
}

struct DefaultOutputService: OutputService {
    private let fileService: any FileService

    init(fileService: any FileService) {
        self.fileService = fileService
    }

    @concurrent
    func writeSettingsBundle(for acknowledgments: [Acknowledgment], at url: URL) async throws(GeneratorError) -> [URL] {
        #warning("TODO: Write settings bundle")
        return []
    }

    @concurrent
    func writeJson(for acknowledgments: [Acknowledgment], at url: URL) async throws(GeneratorError) -> URL {
        // Remove any existing file first.
        try await fileService.removeItem(at: url)

        #warning("TODO: Write json file")
        fatalError("Not yet implemented")
    }
}
