import Foundation

public enum EventKind: String, Sendable, CaseIterable {
    case user = "User message", request = "Inference request", output = "Model output", call = "Tool call", result = "Tool result", context = "Carried context", diagnostic = "Diagnostic"
    public var symbol: String { switch self {
    case .user: "person.fill"; case .request: "cpu"; case .output: "text.bubble"; case .call: "wrench.and.screwdriver"; case .result: "arrow.turn.down.right"; case .context: "text.alignleft"; case .diagnostic: "exclamationmark.triangle"
    } }
}
public struct SourceRef: Sendable, Hashable {
    public var offset: UInt64
    public var length: Int
    public var line: Int
    public var endLine: Int
    public var digest: String = ""
}
public struct Evidence: Sendable, Hashable {
    public var source: SourceRef
    public var message: Int? = nil
    public var call: Int? = nil
    public var generated = false
}
public struct InspectorEvent: Identifiable, Sendable {
    public var id: String
    public var kind: EventKind
    public var title: String
    public var summary: String
    public var timestamp: String
    public var note: String
    public var evidence: Evidence
    public var toolID: String? = nil
    public var linkedEvent: String? = nil
    public var requestID: String? = nil
}
public struct InspectorTurn: Identifiable, Sendable {
    public var id: String
    public var title: String
    public var group: Int
    public var observed: String
    public var events: [InspectorEvent]
    public var requests: Int { events.filter { $0.kind == .request }.count }
    public var calls: Int { events.filter { $0.kind == .call }.count }
}
public struct LogSnapshot: Sendable {
    public var url: URL
    public var size: UInt64
    public var inode: UInt64
    public var modified: Date
    public var turns: [InspectorTurn]
    public var recordCount: Int
    public var warnings: [String]
    public var requestCount: Int { turns.reduce(0) { $0 + $1.requests } }
    public var callCount: Int { turns.reduce(0) { $0 + $1.calls } }
}
public struct EventDetail: Sendable {
    public var readable: String
    public var structured: String
    public var raw: String
}
public enum InspectorError: LocalizedError {
    case invalid(String)
    public var errorDescription: String? { if case .invalid(let s) = self { s } else { "Unable to read log." } }
}
