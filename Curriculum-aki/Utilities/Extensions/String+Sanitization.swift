import Foundation

extension String {
    /// Sanitize a string for use as a file name by replacing invalid characters.
    ///
    /// Removes characters such as `/`, `:`, `\`, `*`, `?`, `"`, `<`, `>`, `|`
    /// and replaces them with underscores. If the result is empty after trimming,
    /// returns the provided `fallback`.
    ///
    /// - Parameter fallback: The fallback string to return if sanitization yields
    ///   an empty result. Defaults to `"curriculum_schedule"`.
    /// - Returns: A sanitized string safe for use as a file name.
    func sanitizedFileName(fallback: String = "curriculum_schedule") -> String {
        let invalid = CharacterSet(charactersIn: "/:\\*?\"<>|")
        let parts = self.components(separatedBy: invalid)
        let safe = parts.joined(separator: "_")
        let trimmed = safe.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? fallback : "curriculum_\(trimmed)"
    }
}
