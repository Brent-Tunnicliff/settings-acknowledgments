// Copyright © 2026 Brent Tunnicliff <brent@tunnicliff.dev>

import ArgumentParser
import Foundation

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
        let derivedDataService = DefaultDerivedDataService(fileService: fileService)
        let licenseService = DefaultLicenseService(fileService: fileService)
        let acknowledgmentsService = DefaultAcknowledgmentsService(
            derivedDataService: derivedDataService,
            fileService: fileService,
            licenseService: licenseService
        )

        let acknowledgments = try await acknowledgmentsService.generateAcknowledgments(projectPath: projectPath)
        #warning("TODO: Write the acknowledgments to file")
        print(acknowledgments)
    }
}
