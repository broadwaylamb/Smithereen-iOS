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
import SmithereenAPI

struct InvalidRequestError: TechnicalError {
    var urlRequest: URLRequest
    var error: SmithereenAPIError

    var technicalInfo: String {
        let message: String
        switch error.code {
        case .executeFailedToCompile:
            message = executeError(isCompilationError: true)
        case .executeRuntimeError:
            message = executeError(isCompilationError: false)
        default:
            message = error.message
        }

        return """
            \(message)
            
            Problematic request:
            \(urlRequest.render())
            """
    }

    private func executeError(isCompilationError: Bool) -> String {
        let process = isCompilationError ? "compiling" : "executing"
        if let code = error[requestParameter: "code"] {
            return """
            An error occurred when \(process) the following Execute script:
            \(code)
            
            Error:
            \(error.message)
            """
        } else {
            return """
            An error occurred when \(process) an Execute script.
            
            Error:
            \(error.message)
            """
        }
    }
}

extension InvalidRequestError: LocalizedError {
    var errorDescription: String? {
        String(localized: """
            Incorrect request format. \
            Please report this error to the application developer.
            """)
    }
}
