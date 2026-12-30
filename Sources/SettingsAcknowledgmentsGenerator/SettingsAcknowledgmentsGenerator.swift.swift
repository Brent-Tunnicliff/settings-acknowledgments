// Copyright © 2026 Brent Tunnicliff <brent@tunnicliff.dev>

import ArgumentParser
import Foundation
import SettingsAcknowledgments

@main
struct SettingsAcknowledgmentsGenerator: AsyncParsableCommand {
    @Option(name: .long, help: "The path to DerivedData.")
    var derivedDataPath: String? = nil

    @Option(name: .long, help: "The path to the xcodeproj or xcworkspace file.")
    var projectPath: String

    @Option(name: .long, help: "The path to Settings.bundle for generating the acknowledgments files.")
    var settingsBundlePath: String

    mutating func run() async throws {
        let fileService = DefaultFileService(customDerivedDataPath: derivedDataPath)
        let acknowledgments = try await getAcknowledgments(fileService: fileService)
        let filesWritten = try await writeOutputs(
            acknowledgments: acknowledgments,
            fileService: fileService
        )

        #warning("Report files written")
    }

    private func getAcknowledgments(fileService: any FileService) async throws -> [Acknowledgment] {
        let acknowledgmentsService = DefaultAcknowledgmentsService(
            derivedDataService: DefaultDerivedDataService(fileService: fileService),
            fileService: fileService,
            licenseService: DefaultLicenseService(fileService: fileService)
        )

        return try await acknowledgmentsService.generateAcknowledgments(projectPath: projectPath)
    }

    private func writeOutputs(
        acknowledgments: [Acknowledgment],
        fileService: any FileService
    ) async throws -> [URL] {
        let outputService = DefaultOutputService(fileService: fileService)
        let settingsBundleURL = URL(filePath: settingsBundlePath)
        async let settingsBundleFilesWritten = outputService.writeSettingsBundle(
            for: acknowledgments,
            at: settingsBundleURL
        )

        let jsonFileURL = settingsBundleURL.deletingLastPathComponent()
            .appending(component: Acknowledgment.filename)
            .appendingPathExtension(Acknowledgment.extensionName)
        async let jsonFileWritten = outputService.writeJson(for: acknowledgments, at: jsonFileURL)

        return try await settingsBundleFilesWritten + [jsonFileWritten]
    }
}
