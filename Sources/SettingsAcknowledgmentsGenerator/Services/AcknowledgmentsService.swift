// Copyright © 2026 Brent Tunnicliff <brent@tunnicliff.dev>

import Foundation
import SettingsAcknowledgments

protocol AcknowledgmentsService: Sendable {
    @concurrent
    func generateAcknowledgments(projectPath: String) async throws(GeneratorError) -> [Acknowledgment]
}

struct DefaultAcknowledgmentsService: AcknowledgmentsService {
    private static let decoder = JSONDecoder()
    private let derivedDataService: any DerivedDataService
    private let fileService: any FileService
    private let licenseService: any LicenseService

    init(
        derivedDataService: any DerivedDataService,
        fileService: any FileService,
        licenseService: any LicenseService
    ) {
        self.derivedDataService = derivedDataService
        self.fileService = fileService
        self.licenseService = licenseService
    }

    @concurrent
    func generateAcknowledgments(projectPath: String) async throws(GeneratorError) -> [Acknowledgment] {
        let url = URL(filePath: projectPath)
        let packageResolvedLocation = try url.packageResolvedLocation
        async let buildDirectory = derivedDataService.buildDirectory(for: url)
        let data = try await fileService.contents(at: packageResolvedLocation)

        let resolved: PackageResolved
        do {
            resolved = try Self.decoder.decode(PackageResolved.self, from: data)
        } catch {
            throw GeneratorError(
                message: "Failed to decode '\(packageResolvedLocation.absoluteString)'",
                cause: error
            )
        }

        do {
            return try await map(buildDirectory: buildDirectory, resolved: resolved)
        } catch {
            throw .unwrap(error)
        }
    }

    private func map(
        buildDirectory: URL,
        resolved: PackageResolved
    ) async throws(GeneratorError) -> [Acknowledgment] {
        do {
            return try await withThrowingTaskGroup { group in
                for pin in resolved.pins {
                    group.addTask {
                        try await map(buildDirectory: buildDirectory, pin: pin)
                    }
                }

                var results: [Acknowledgment] = []

                for try await result in group {
                    results.append(result)
                }

                return results.sorted {
                    $0.identity < $1.identity
                }
            }
        } catch {
            throw .unwrap(error)
        }
    }

    @concurrent
    private func map(
        buildDirectory: URL,
        pin: PackageResolved.Pin
    ) async throws(GeneratorError) -> Acknowledgment {
        Acknowledgment(
            identity: pin.identity,
            license: try await resolveLicense(
                at: pin.licenseLocation(buildDirectory: buildDirectory)
            ),
            state: pin.state.asAcknowledgmentState,
            webpage: pin.webpage
        )
    }

    private func resolveLicense(at url: URL?) async throws(GeneratorError) -> String? {
        guard let url else {
            return nil
        }

        return try await licenseService.resolveLicense(at: url)
    }
}

extension PackageResolved.Pin {
    fileprivate var webpage: URL? {
        guard
            let webpage = URL(string: location),
            // We only give an option for navigating to the webpage if the location is a compatible url.
            ["http", "https"].contains(webpage.scheme)
        else {
            return nil
        }

        return webpage
    }

    fileprivate func licenseLocation(buildDirectory: URL) -> URL? {
        switch kind {
        case .localSourceControl:
            localSourceControlLicenseLocation()
        case .remoteSourceControl:
            remoteSourceControlLicenseLocation(buildDirectory: buildDirectory)
        case .registry:
            registryLicenseLocation(buildDirectory: buildDirectory)
        }
    }

    private func localSourceControlLicenseLocation() -> URL {
        URL(filePath: location)
    }

    private func remoteSourceControlLicenseLocation(buildDirectory: URL) -> URL? {
        guard let remoteURL = URL(string: location) else {
            return nil
        }

        let directoryName = remoteURL.deletingPathExtension().lastPathComponent
        return buildDirectory
            .appending(component: "SourcePackages")
            .appending(component: "checkouts")
            .appending(component: directoryName)
    }

    private func registryLicenseLocation(buildDirectory: URL) -> URL? {
        let components = identity.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: true)
        guard let version = state.version, components.count == 2 else {
            return nil
        }

        return buildDirectory
            .appending(component: "SourcePackages")
            .appending(component: "registry")
            .appending(component: "downloads")
            .appending(component: components[0])
            .appending(component: components[1])
            .appending(component: version)
    }
}

extension PackageResolved.State {
    fileprivate var asAcknowledgmentState: Acknowledgment.State {
        Acknowledgment.State(
            version: version,
            branch: branch,
            revision: revision
        )
    }
}

extension URL {
    fileprivate var packageResolvedLocation: URL {
        get throws(GeneratorError) {
            switch pathExtension {
            case "xcodeproj": packageResolvedLocationForXcodeProject
            case "xcworkspace": packageResolvedLocationForXcodeWorkspace
            default:
                throw GeneratorError(
                    description: "Unsupported project type '\(lastPathComponent)'"
                )
            }
        }
    }

    private var packageResolvedLocationForXcodeProject: URL {
        appendingPathComponent("project.xcworkspace")
            .packageResolvedLocationForXcodeWorkspace
    }

    private var packageResolvedLocationForXcodeWorkspace: URL {
        appendingPathComponent("xcshareddata")
            .appendingPathComponent("swiftpm")
            .appendingPathComponent("Package.resolved")
    }
}
