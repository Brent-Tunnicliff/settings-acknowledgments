// Copyright © 2026 Brent Tunnicliff <brent@tunnicliff.dev>

import Foundation

struct GeneratorError: CustomStringConvertible, Error {
    let description: String

    init(description: String) {
        self.description = description
    }

    init(message: String, cause: any Error) {
        self.init(
            description: "\(message), cause: \(cause.localizedDescription)"
        )
    }
}

extension GeneratorError {
    /// Attempts of resolve error as `GeneratorError` with a generic fallback.
    ///
    /// Some async methods erase error types back to the protocol, so this is a connivence way to map it back.
    static func unwrap(_ cause: any Error) -> GeneratorError {
        if let cause = cause as? GeneratorError {
            cause
        } else {
            GeneratorError(
                message: "Unexpected error type",
                cause: cause
            )
        }
    }
}
