// Copyright © 2026 Brent Tunnicliff <brent@tunnicliff.dev>

package import Foundation

package struct Acknowledgment: Codable, Sendable {
    /// The name of the file that contains a list of these types.
    package static let filename = "acknowledgments"

    /// The extension for the file that contains a list of these types.
    package static let extensionName = "json"

    package let identity: String
    package let license: String?
    package let state: State
    package let webpage: URL?

    package init(identity: String, license: String?, state: State, webpage: URL?) {
        self.identity = identity
        self.license = license
        self.state = state
        self.webpage = webpage
    }
}

extension Acknowledgment {
    package struct State: Codable, Sendable {
        package let version: String?
        package let branch: String?
        package let revision: String?

        package init(version: String?, branch: String?, revision: String?) {
            self.version = version
            self.branch = branch
            self.revision = revision
        }
    }
}
