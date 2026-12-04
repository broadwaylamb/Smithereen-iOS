// Smithereen for iOS
// Copyright © 2026 Sergej Jaskiewicz
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

import Foundation

/// An error that occured because of incrorrect assumptions in the application code.
protocol TechnicalError: Error {
    var technicalInfo: String { get }
}

extension TechnicalError where Self: LocalizedError {
    var recoverySuggestion: String? {
        String(localized: "Please report this error to the application developer")
    }
}

extension [any CodingKey] {
    /// Renders the coding path using the
    /// [JSONPath](https://en.wikipedia.org/wiki/JSONPath) notation.
    func render() -> String {
        var r = "$"
        for key in self {
            if let int = key.intValue {
                r += "[\(int)]"
            } else {
                r += ".\(key.stringValue)"
            }
        }
        return r
    }
}

extension EncodingError: TechnicalError {
    var technicalInfo: String {
        switch self {
        case .invalidValue(let attemptedValue, let context):
            var info = """
                EncodingError.invalidValue
                
                Coding path: \(context.codingPath.render())
                
                When attempting to encode the following value:
                \(String(reflecting: attemptedValue))
                
                Debug description:
                \(context.debugDescription)
                """

            if let underlyingError = context.underlyingError {
                info += """
                    
                    Underlying error:
                    """
                if let underlyingTechnicalError = underlyingError as? TechnicalError {
                    info += underlyingTechnicalError.technicalInfo
                } else {
                    info += String(describing: underlyingError)
                }
            }
            return info
        @unknown default:
            return String(describing: self)
        }
    }
}

extension DecodingError: TechnicalError {
    private var caseNameAndContext: (String, DecodingError.Context)? {
        switch self {
        case .typeMismatch(_, let c):
            return ("typeMismatch", c)
        case .valueNotFound(_, let c):
            return ("valueNotFound", c)
        case .keyNotFound(_, let c):
            return ("keyNotFound", c)
        case .dataCorrupted(let c):
            return ("dataCorrupted", c)
        @unknown default:
            return nil
        }
    }

    var technicalInfo: String {
        guard let (caseName, context) = caseNameAndContext else {
            return String(describing: self)
        }
        var info = """
            DecodingError.\(caseName)
            
            Coding path: \(context.codingPath.render())
            """

        switch self {
        case .typeMismatch(let expectedType, _), .valueNotFound(let expectedType, _):
            info += """
                
                Expected type: \(expectedType)
                """
        case .keyNotFound(let codingKey, _):
            let renderedKey = codingKey.intValue.map { "Index \($0)" }
                ?? "\"\(codingKey.stringValue)\""
            info += """
                
                Missing key: \(renderedKey)
                """
        default: break
        }

        info += """
            
            Debug description: \(context.debugDescription)
            """

        if let underlyingError = context.underlyingError {
            info += """
                
                Underlying error:
                """
            if let underlyingTechnicalError = underlyingError as? TechnicalError {
                info += underlyingTechnicalError.technicalInfo
            } else {
                info += String(describing: underlyingError)
            }
        }

        return info
    }
}
