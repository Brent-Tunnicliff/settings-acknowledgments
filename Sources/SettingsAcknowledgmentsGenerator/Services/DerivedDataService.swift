// Copyright © 2026 Brent Tunnicliff <brent@tunnicliff.dev>

import Foundation

protocol DerivedDataService: Sendable {
    func buildDirectory(for project: URL) async throws(GeneratorError) -> URL
}

struct DefaultDerivedDataService: DerivedDataService {
    private let fileService: any FileService

    init(fileService: any FileService) {
        self.fileService = fileService
    }

    // Based on <https://github.com/felixherrmann/swift-package-list/blob/b6ed6905f878d12193570720c5b087c937f506d3/Sources/SwiftPackageListCore/Directories/DerivedData.swift#L33>.
    func buildDirectory(for project: URL) async throws(GeneratorError) -> URL {
        let derivedDataLocation = fileService.derivedData
        let buildDirectories = try await fileService.contentsOfDirectory(
            at: derivedDataLocation.resolvingSymlinksInPath(),
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )

        do {
            return try await withThrowingTaskGroup { group in
                for buildDirectory in buildDirectories {
                    group.addTask {
                        try await `is`(buildDirectory: buildDirectory, for: project) ? buildDirectory : nil
                    }
                }

                for try await result in group {
                    guard let result else {
                        continue
                    }

                    group.cancelAll()
                    return result
                }

                throw GeneratorError(
                    description: """
                    Unable to find build directory for '\(project.path)' in '\(derivedDataLocation.absoluteString)'
                    """
                )
            }
        } catch {
            throw .unwrap(error)
        }
    }

    @concurrent
    private func `is`(buildDirectory: URL, for project: URL) async throws(GeneratorError) -> Bool {
        let buildFiles = try await fileService.contentsOfDirectory(
            at: buildDirectory,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        )

        guard let infoPlistFile = buildFiles.first(where: { $0.lastPathComponent == "info.plist" }) else {
            return false
        }

        let infoPlist: InfoPlist
        do {
            let infoPlistData = try Data(contentsOf: infoPlistFile)
            infoPlist = try PropertyListDecoder().decode(InfoPlist.self, from: infoPlistData)
        } catch {
            throw GeneratorError(
                message: "Unable to parse contents of '\(infoPlistFile.absoluteString)'",
                cause: error
            )
        }

        return infoPlist.workspacePath == project.path
    }
}

extension DefaultDerivedDataService {
    private struct InfoPlist: Decodable {
        let workspacePath: String

        enum CodingKeys: String, CodingKey {
            case workspacePath = "WorkspacePath"
        }
    }
}
