import XCTest
@testable import InspectorCore

final class CoreBoundaryTests: XCTestCase {
    func testResultSummaryDecisionTable() {
        let cases: [(String, String)] = [
            (#"{"success":true,"output":"done"}"#, "done"),
            (#"{"exit_code":2}"#, "Reported error · Nonzero exit code or unsuccessful result"),
            (#"{"success":false,"stderr":"first\nlast\n","output":"fallback"}"#, "Reported error · last"),
            (#"{"error":"primary","stderr":"secondary","output":"third"}"#, "Reported error · primary"),
            (#"{"success":false,"output":"fallback"}"#, "Reported error · fallback"),
            ("plain\ntext", "plain text"),
            ("{broken", "{broken")
        ]
        for (input, expected) in cases {
            XCTAssertEqual(LogReader.resultSummary(input), expected, input)
            let wrapped =
                "<untrusted_tool_result source=\"fixture\">\nSafety preamble\n\n\(input)\n</untrusted_tool_result>"
            XCTAssertEqual(LogReader.resultPayload(wrapped), input)
            XCTAssertEqual(LogReader.resultSummary(wrapped), expected)
        }
        for malformed in [
            "<untrusted_tool_result source=\"x\">\n\nmissing close",
            "<untrusted_tool_result source=\"x\">no separator</untrusted_tool_result>",
            "ordinary text\n\n</untrusted_tool_result>"
        ] {
            XCTAssertEqual(LogReader.resultPayload(malformed), malformed)
        }
    }

    func testDurationRoundingBoundaries() {
        let cases: [(Double, String)] = [
            (59.9, "59.9 s"), (59.96, "1m 0.0s"), (60, "1m 0.0s"), (119.96, "2m 0.0s"), (3599.9, "59m 59.9s"),
            (3599.96, "1h 0m 0.0s"), (3600, "1h 0m 0.0s")
        ]
        for (seconds, expected) in cases {
            let metrics = TurnMetrics(
                peakPromptTokens: nil, contextComplete: false, elapsedSeconds: seconds, hasTerminalCompletion: false)
            XCTAssertEqual(metrics.durationValue, expected, "\(seconds)")
        }
    }

    func testElapsedKeepsSignedSpanAndRejectsInvalidTimestamps() {
        XCTAssertNil(EvidenceBuilder.elapsed("invalid", "2026-11-27 10:00:00,000"))
        XCTAssertNil(EvidenceBuilder.elapsed("2026-11-27 10:00:00,000", "invalid"))
        XCTAssertEqual(EvidenceBuilder.elapsed("2026-11-27 10:00:01,000", "2026-11-27 10:00:00,000"), -1)
    }
}
