// Copyright © 2026 Brent Tunnicliff <brent@tunnicliff.dev>

/// The contents of the `Package.resolved` file.
///
/// Based on [v3](https://github.com/swiftlang/swift-package-manager/blob/899df27cf122f654fb6114632d8b48500afcb72c/Sources/PackageGraph/ResolvedPackagesStore.swift#L507)
/// which was introduced in Swift 5.10.
struct PackageResolved: Sendable {
    static let version = 3

    let pins: [Pin]
}

extension PackageResolved: Decodable {
    private enum CodingKeys: CodingKey {
        case pins, version
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let version = try container.decode(Int.self, forKey: .version)

        guard version == Self.version else {
            throw GeneratorError(
                description: "Expect Package.resolved version \(Self.version), found \(version)."
            )
        }

        self.pins = try container.decode([PackageResolved.Pin].self, forKey: .pins)
    }
}

extension PackageResolved {
    struct Pin: Decodable, Sendable {
        let identity: String
        let kind: Kind
        let location: String
        let originalLocation: String?
        let state: State
    }

    enum Kind: String, Decodable, Sendable {
        case localSourceControl
        case remoteSourceControl
        case registry
    }

    struct State: Decodable, Sendable {
        let version: String?
        let branch: String?
        let revision: String?
    }
}
