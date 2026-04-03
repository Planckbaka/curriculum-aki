import Foundation
import Testing
@testable import Curriculum_aki

@Suite("SSE Parser")
struct SSEParserTests {
    let parser = SSEParser()

    // MARK: - Single Line Parsing

    @Test("parseLine extracts content delta from valid SSE data line")
    func parseLineExtractsContent() throws {
        let json = """
        data: {"choices":[{"delta":{"content":"Hello"}}]}
        """
        let result = try parser.parseLine(json)
        #expect(result == "Hello")
    }

    @Test("parseLine returns nil for non-data lines")
    func parseLineReturnsNilForNonData() throws {
        #expect(try parser.parseLine("") == nil)
        #expect(try parser.parseLine(": comment") == nil)
        #expect(try parser.parseLine("event: message") == nil)
        #expect(try parser.parseLine("id: 123") == nil)
    }

    @Test("parseLine returns nil for [DONE] signal")
    func parseLineReturnsNilForDone() throws {
        let result = try parser.parseLine("data: [DONE]")
        #expect(result == nil)
    }

    @Test("parseLine returns nil for empty delta content")
    func parseLineHandlesEmptyDeltaContent() throws {
        let json = """
        data: {"choices":[{"delta":{"role":"assistant"}}]}
        """
        let result = try parser.parseLine(json)
        #expect(result == nil)
    }

    @Test("parseLine returns nil for empty choices array")
    func parseLineHandlesEmptyChoices() throws {
        let json = """
        data: {"choices":[]}
        """
        let result = try parser.parseLine(json)
        #expect(result == nil)
    }

    @Test("parseLine extracts multi-byte content (Chinese)")
    func parseLineExtractsChineseContent() throws {
        let json = """
        data: {"choices":[{"delta":{"content":"你好世界"}}]}
        """
        let result = try parser.parseLine(json)
        #expect(result == "你好世界")
    }

    @Test("parseLine throws decodingFailed for invalid JSON")
    func parseLineThrowsOnInvalidJSON() {
        #expect {
            try parser.parseLine("data: not-json")
        } throws: { error in
            error as? AIServiceError == .decodingFailed
        }
    }

    @Test("parseLine handles content with special characters")
    func parseLineHandlesSpecialChars() throws {
        let json = """
        data: {"choices":[{"delta":{"content":"Line 1\\nLine 2"}}]}
        """
        let result = try parser.parseLine(json)
        #expect(result == "Line 1\nLine 2")
    }

    // MARK: - Batch Parsing

    @Test("parseLines extracts content from multiple SSE lines")
    func parseLinesExtractsMultiple() throws {
        let lines = [
            "data: {\"choices\":[{\"delta\":{\"content\":\"Hello\"}}]}",
            ": this is a comment",
            "data: {\"choices\":[{\"delta\":{\"content\":\" World\"}}]}",
            "data: [DONE]",
            "data: {\"choices\":[{\"delta\":{\"content\":\"After done\"}}]}",
        ]
        let results = try parser.parseLines(lines)
        #expect(results == ["Hello", " World", "After done"])
    }

    @Test("parseLines returns empty array for non-data lines only")
    func parseLinesReturnsEmptyForNonData() throws {
        let lines = [
            ": comment",
            "event: message",
            "",
        ]
        let results = try parser.parseLines(lines)
        #expect(results.isEmpty)
    }

    @Test("parseLines accumulates content deltas into a full message")
    func parseLinesAccumulatesFullMessage() throws {
        let lines = [
            "data: {\"choices\":[{\"delta\":{\"content\":\"The \"}}]}",
            "data: {\"choices\":[{\"delta\":{\"content\":\"quick \"}}]}",
            "data: {\"choices\":[{\"delta\":{\"content\":\"brown \"}}]}",
            "data: {\"choices\":[{\"delta\":{\"content\":\"fox\"}}]}",
            "data: [DONE]",
        ]
        let results = try parser.parseLines(lines)
        let fullMessage = results.joined()
        #expect(fullMessage == "The quick brown fox")
    }

    // MARK: - Edge Cases

    @Test("parseLine handles data with trailing whitespace")
    func parseLineHandlesTrailingWhitespace() throws {
        let json = """
        data: {"choices":[{"delta":{"content":"test"}}]}
        """
        let result = try parser.parseLine(json)
        #expect(result == "test")
    }

    @Test("parseLine handles empty string content delta")
    func parseLineHandlesEmptyContent() throws {
        let json = """
        data: {"choices":[{"delta":{"content":""}}]}
        """
        let result = try parser.parseLine(json)
        #expect(result == "")
    }
}
