// Copyright © 2026 Brent Tunnicliff <brent@tunnicliff.dev>

import Foundation
import RegexBuilder

protocol LicenseService: Sendable {
    @concurrent
    func resolveLicense(at url: URL) async throws(GeneratorError) -> String?
}

/// Resolves the license if it exists.
///
/// Based on the solution in [swift-package-list](https://github.com/felixherrmann/swift-package-list/blob/b6ed6905f878d12193570720c5b087c937f506d3/Sources/SwiftPackageListCore/Files/License.swift#L20),
/// and in [licensee](https://github.com/licensee/licensee/blob/8520a16f1110ed4a942617ac53fec7de8941148e/lib/licensee/project_files/license_file.rb#L3)
struct DefaultLicenseService: LicenseService {
    private static let fileNameRegex = RegexStorage()
    private let fileService: any FileService

    init(fileService: any FileService) {
        self.fileService = fileService
    }

    @concurrent
    func resolveLicense(at url: URL) async throws(GeneratorError) -> String? {
        let contentsOfDirectory = try await fileService.contentsOfDirectory(
            at: url.resolvingSymlinksInPath(),
            includingPropertiesForKeys: [.isRegularFileKey],
            options: .skipsHiddenFiles
        )
        let files = contentsOfDirectory.filter {
            (try? $0.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true
        }

        // Seems unlikely that a repo would have multiple license files, but lets account for that just in case.
        var highestPriorityMatch: (priority: Int, file: URL)?
        for file in files {
            guard
                let matchPriority = await Self.fileNameRegex.getMatchPriority(for: file.lastPathComponent),
                matchPriority < (highestPriorityMatch?.priority ?? .max)
            else {
                continue
            }

            highestPriorityMatch = (matchPriority, file)
        }

        guard let file = highestPriorityMatch?.file else {
            return nil
        }

        let data = try await fileService.contents(at: file)
        return String(data: data, encoding: .utf8)
    }
}

extension DefaultLicenseService {
    /// Regex is not Sendable, so wrapping it in an actor so we can call it as needed.
    private actor RegexStorage {
        private let filenameRegex: [Regex] = {
            // List of extensions to give preference to
            let preferredExtension = /\.(?:md|markdown|txt|html)/

            // Regex to match any extension and periods in version numbers except a few unlikely as license
            // texts with complex filenames
            let otherExtension = /\.(?!xml|sh|go|gemspec)([^.\/]|\.\d)+/

            // Regex to match any extension and periods in version numbers
            let anyExtension = /\.([^.\/]|\.\d)+/

            // Regex to match any extension and periods in version numbers except .spdx or .header
            let anyExtensionWithExtraRestrictions = /\.(?!spdx|header)([^.\/]|\.\d)+/

            // Regex to match, LICENSE, LICENCE, unlicense, etc.
            let license = /(?:un)?licen[sc]e/

            // Regex to match COPYING
            let copying = /copying/

            // Regex to match COPYRIGHT
            let copyright = /copyright/

            // Regex to match OFL
            let openFont = /ofl/

            // Regex to match PATENTS
            let patents = /patents/

            let preferredFileNames: [Regex<AnyRegexOutput>] = [
                // LICENSE
                license.asAnyRegexOutput,

                // LICENSE.md
                Regex {
                    license
                    preferredExtension
                }.asAnyRegexOutput,

                // COPYING
                copying.asAnyRegexOutput,

                // COPYING.md
                Regex {
                    copying
                    preferredExtension
                }.asAnyRegexOutput,

                // LICENSE.textile
                Regex {
                    license
                    anyExtensionWithExtraRestrictions
                }.asAnyRegexOutput,

                // COPYING.textile
                Regex {
                    copying
                    anyExtension
                }.asAnyRegexOutput,

                // LICENSE-MIT
                Regex {
                    license
                    /[-_]/
                    /[^.]*/
                    Optionally {
                        preferredExtension
                    }
                }.asAnyRegexOutput,

                // COPYING-MIT
                Regex {
                    copying
                    /[-_]/
                    /[^.]*/
                    Optionally {
                        otherExtension
                    }
                }.asAnyRegexOutput,

                // MIT-LICENSE-MIT
                Regex {
                    /\w+/
                    /[-_]/
                    license
                    /[^.]*/
                    Optionally {
                        otherExtension
                    }
                }.asAnyRegexOutput,

                // MIT-COPYING
                Regex {
                    /\w+/
                    /[-_]/
                    copying
                    /[^.]*/
                    Optionally {
                        otherExtension
                    }
                }.asAnyRegexOutput,

                // OFL.md
                Regex {
                    openFont
                    preferredExtension
                }.asAnyRegexOutput,

                // OFL.textile
                Regex {
                    openFont
                    otherExtension
                }.asAnyRegexOutput,

                // OFL
                openFont.asAnyRegexOutput,

                // COPYRIGHT
                copyright.asAnyRegexOutput,

                // COPYRIGHT.txt
                Regex {
                    copyright
                    preferredExtension
                }.asAnyRegexOutput,

                // COPYRIGHT.textile
                Regex {
                    copyright
                    otherExtension
                }.asAnyRegexOutput,

                // COPYRIGHT-MIT
                Regex {
                    copyright
                    /[-_]/
                    /[^.]*/
                    Optionally {
                        otherExtension
                    }
                }.asAnyRegexOutput,

                // PATENTS
                patents.asAnyRegexOutput,

                // PATENTS.txt
                Regex {
                    patents
                    otherExtension
                }.asAnyRegexOutput,
            ]

            // Apply the start, end and ignore case to all.
            return preferredFileNames.map { contents in
                Regex {
                    Anchor.startOfSubject
                    contents
                    Anchor.endOfSubject
                }.ignoresCase()
            }
        }()

        /// Returns the priority of the match based on an array offset, or nil if not found.
        ///
        /// 0 means highest priority, then 1, etc.
        func getMatchPriority(for filename: String) -> Int? {
            for (offset, regex) in filenameRegex.enumerated() where filename.wholeMatch(of: regex) != nil {
                return offset
            }

            return nil
        }
    }
}

extension Regex {
    fileprivate var asAnyRegexOutput: Regex<AnyRegexOutput> {
        Regex<AnyRegexOutput>(self)
    }
}
