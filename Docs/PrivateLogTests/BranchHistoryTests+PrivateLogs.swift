import XCTest
@testable import InspectorCore

// Internal regression checks: requires private log fixtures. Exclude from public release.
extension BranchHistoryTests {
    func testActualReviewNotificationRetainsAllEvidenceWithoutDuplicatingCalls() throws {
        guard let path = ProcessInfo.processInfo.environment["INSPECTOR_COMPLETION_LOG"] else { throw XCTSkip("Enable native completion log checks") }
        let s = try LogReader.load(URL(fileURLWithPath: path))
        let original = try XCTUnwrap(s.turns.first { $0.requests == 42 && $0.title.hasPrefix("Please do a careful code review") })
        let notification = try XCTUnwrap(s.turns.first { $0.title == "Background process notification · proc_83ecb8f3fb31" })
        XCTAssertEqual(notification.group, original.group)
        XCTAssertEqual(notification.requests, 1); XCTAssertEqual(notification.calls, 0)
        XCTAssertFalse(notification.events.contains { $0.kind == .result })
        XCTAssertEqual(s.turns.filter { $0.group == original.group && $0.title == original.title }.count, 1)
        XCTAssertEqual(original.calls, 61)
        let originalCalls = Set(original.events.filter { $0.kind == .call }.compactMap(\.toolID))
        let conversationCalls = s.turns.filter { $0.group == original.group }.flatMap(\.events).filter { $0.kind == .call && originalCalls.contains($0.toolID ?? "") }
        XCTAssertEqual(conversationCalls.count, 61)
        let event = try XCTUnwrap(notification.events.first { $0.kind == .request })
        XCTAssertEqual(event.continuation?.retainedMessages, 104)
        XCTAssertEqual(event.continuation?.totalMessages, 106)
        XCTAssertEqual(event.metrics?.previousRequest, original.events.last { $0.kind == .request }?.id)
        let detail = try LogReader.detail(event, snapshot: s)
        XCTAssertTrue(detail.readable.contains("106 total, 2 newly introduced, 104 retained"))
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(detail.structured.utf8)) as? [String: Any])
        let messages = try XCTUnwrap(object["messages"] as? [[String: Any]])
        XCTAssertEqual(messages.flatMap { $0["tool_calls"] as? [Any] ?? [] }.count, 61)
        XCTAssertEqual(messages.filter { $0["role"] as? String == "tool" }.count, 61)
        XCTAssertTrue(detail.raw.contains("proc_83ecb8f3fb31")); XCTAssertNotNil(detail.tree)
        XCTAssertEqual(original.events.last { $0.kind == .request }?.completion?.finishReason, "stop")
        XCTAssertEqual(original.metrics.peakPromptTokens, 179590)
        XCTAssertEqual(original.metrics.elapsedSeconds ?? 0, 1710.846, accuracy: 0.001)
    }
}
