import Foundation
import OSLog

// MARK: - SSE Parser

/// Parses Server-Sent Events from a byte stream.
///
/// Handles the `data: {...}` format and `[DONE]` termination signal.
/// Extracts `choices[0].delta.content` from each event.
struct SSEParser: Sendable {

    /// Parse a single SSE line and extract the content delta, if any.
    ///
    /// - Parameter line: A raw line from the SSE stream (may include `data: ` prefix).
    /// - Returns: The extracted content string, or `nil` if the line is not a data event.
    /// - Throws: `AIServiceError.decodingFailed` if JSON parsing fails on a non-DONE line.
    func parseLine(_ line: String) throws -> String? {
        // SSE lines may have "data: " prefix; strip it
        guard line.hasPrefix("data: ") else { return nil }

        let jsonString = String(line.dropFirst(6)).trimmingCharacters(in: .whitespacesAndNewlines)

        // Termination signal
        guard jsonString != "[DONE]" else { return nil }

        guard let data = jsonString.data(using: .utf8) else {
            throw AIServiceError.decodingFailed
        }

        return try extractContent(from: data)
    }

    /// Parse a batch of SSE lines, collecting all content deltas.
    func parseLines(_ lines: [String]) throws -> [String] {
        var results: [String] = []
        for line in lines {
            if let content = try parseLine(line) {
                results.append(content)
            }
        }
        return results
    }

    // MARK: - Private

    private func extractContent(from data: Data) throws -> String? {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw AIServiceError.decodingFailed
        }

        guard let choices = json["choices"] as? [[String: Any]],
              let firstChoice = choices.first,
              let delta = firstChoice["delta"] as? [String: Any] else {
            // Some events have empty choices (e.g., role-only events) — not an error
            return nil
        }

        return delta["content"] as? String
    }
}
