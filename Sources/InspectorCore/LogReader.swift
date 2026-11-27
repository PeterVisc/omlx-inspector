import Foundation
import CryptoKit

struct LogRecord: Sendable {
    var source: SourceRef
    var timestamp: String
    var logger: String
    var level: String
    var body: String
    var context: String = "-"
}

public enum LogReader {
    static let maximumRecord = 64 * 1024 * 1024
    static let header = try! NSRegularExpression(
        pattern:
            LogGrammar.header.regex!
    )
    static func captures(_ pattern: String, _ value: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
            let match = regex.firstMatch(in: value, range: NSRange(value.startIndex..., in: value))
        else { return nil }
        return (1..<match.numberOfRanges).map { Range(match.range(at: $0), in: value).map { String(value[$0]) } ?? "" }
    }
    static func metadata(_ url: URL) throws -> (UInt64, UInt64, Date) {
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        guard attributes[.type] as? FileAttributeType == .typeRegular else {
            throw InspectorError.invalid("Choose a regular log file.")
        }
        return (
            (attributes[.size] as? NSNumber)?.uint64Value ?? 0,
            (attributes[.systemFileNumber] as? NSNumber)?.uint64Value ?? 0,
            attributes[.modificationDate] as? Date ?? .distantPast
        )
    }
    static func json(_ record: LogRecord) throws -> [String: Any] {
        guard let range = record.body.range(of: LogGrammar.requestBodySeparator),
            let object = try JSONSerialization.jsonObject(with: Data(record.body[range.upperBound...].utf8))
                as? [String: Any]
        else { throw InspectorError.invalid("Unsupported request body") }
        return object
    }
    static func string(_ value: Any?) -> String {
        guard let value, !(value is NSNull) else { return "" }
        if let text = value as? String { return text }
        return pretty(value)
    }
    static func pretty(_ value: Any) -> String {
        guard
            let data = try? JSONSerialization.data(
                withJSONObject: value,
                options: [.prettyPrinted, .sortedKeys, .fragmentsAllowed, .withoutEscapingSlashes])
        else { return String(describing: value) }
        return String(decoding: data, as: UTF8.self)
    }
    static func preview(_ text: String, limit: Int = 180) -> String {
        String(text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ").prefix(limit))
    }
    static func resultPayload(_ content: String) -> String {
        if content.hasPrefix(LogGrammar.resultWrapperOpen),
            let end = content.range(of: LogGrammar.resultWrapperClose, options: .backwards),
            let start = content.range(of: LogGrammar.resultWrapperSeparator), start.upperBound < end.lowerBound
        {
            return String(content[start.upperBound..<end.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return content
    }
    static func resultSummary(_ content: String) -> String {
        let payload = resultPayload(content)
        if let result = try? JSONSerialization.jsonObject(with: Data(payload.utf8)) as? [String: Any] {
            let failure =
                (result["success"] as? Bool == false) || ((result["exit_code"] as? Int ?? 0) != 0)
                || !(string(result["error"]).isEmpty)
            if failure {
                let explanation =
                    [
                        string(result["error"]),
                        string(result["stderr"]).split(separator: "\n").last.map(String.init) ?? "",
                        string(result["output"])
                    ].first { !$0.isEmpty } ?? "Nonzero exit code or unsuccessful result"
                return "Reported error · " + preview(explanation)
            }
            if !string(result["output"]).isEmpty { return preview(string(result["output"])) }
        }
        return preview(payload)
    }
    static func readableObject(_ value: Any) -> String {
        guard let entries = value as? [String: Any],
            entries.values.contains(where: { ($0 as? String)?.contains("\n") == true })
        else { return pretty(value) }
        return entries.keys.sorted().map { key in key + ":\n" + string(entries[key]) }.joined(separator: "\n\n")
    }
    static func withoutReasoning(_ text: String) -> String {
        var result = text
        if let start = result.range(of: LogGrammar.reasoningOpen),
            let end = result.range(of: LogGrammar.reasoningClose, range: start.upperBound..<result.endIndex)
        {
            result.removeSubrange(start.lowerBound..<end.upperBound)
        }
        return result
    }
    static func fingerprint(_ value: Any) -> String {
        let data =
            (try? JSONSerialization.data(withJSONObject: value, options: [.sortedKeys, .fragmentsAllowed])) ?? Data()
        return SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
    public static func load(_ url: URL) throws -> LogSnapshot {
        var index = LogIndex(url: url)
        guard let update = try index.refresh() else { throw InspectorError.invalid("Unable to index source.") }
        return update.snapshot
    }
    static func sourceText(_ source: SourceRef, snapshot: LogSnapshot) throws -> String {
        let (size, inode, modified) = try metadata(snapshot.url)
        guard inode == snapshot.inode, size >= snapshot.size, size != snapshot.size || modified == snapshot.modified
        else {
            throw InspectorError.invalid(
                "The source was replaced, truncated, or rewritten. Reopen the log before inspecting its evidence.")
        }
        let handle = try FileHandle(forReadingFrom: snapshot.url)
        defer { try? handle.close() }
        try handle.seek(toOffset: source.offset)
        let data = try handle.read(upToCount: source.length) ?? Data()
        guard data.count == source.length else {
            throw InspectorError.invalid("Source content is no longer available. Reopen the log.")
        }
        guard SHA256.hash(data: data).description == source.digest else {
            throw InspectorError.invalid(
                "This source record has changed since the snapshot was opened. Reopen the log.")
        }
        return String(decoding: data, as: UTF8.self)
    }
    public static func detail(_ event: InspectorEvent, snapshot: LogSnapshot, includeTree: Bool = true) throws
        -> EventDetail
    {
        try Task.checkCancellation()
        let raw = try sourceText(event.evidence.source, snapshot: snapshot)
        let completionRaw = try event.completion.map { try sourceText($0.source, snapshot: snapshot) }
        if let range = raw.range(of: LogGrammar.requestBodySeparator),
            let json = try? JSONSerialization.jsonObject(with: Data(raw[range.upperBound...].utf8)),
            let payload = json as? [String: Any]
        {
            if let index = event.evidence.message, let messages = payload["messages"] as? [[String: Any]],
                messages.indices.contains(index)
            {
                let message = messages[index]
                if let callIndex = event.evidence.call, let toolCalls = message["tool_calls"] as? [[String: Any]],
                    toolCalls.indices.contains(callIndex)
                {
                    let call = toolCalls[callIndex]
                    let function = call["function"] as? [String: Any] ?? [:]
                    let arguments = string(function["arguments"])
                    let formatted =
                        (try? JSONSerialization.jsonObject(with: Data(arguments.utf8))).map(readableObject) ?? arguments
                    return EventDetail(
                        readable: formatted, structured: pretty(call), raw: raw,
                        tree: includeTree ? try? StructuredValue.parse(pretty(call)) : nil)
                }
                var readable = string(message["content"])
                // Reasoning stays in the structured representation, separately identified by its original key.
                if readable.isEmpty {
                    readable =
                        "No text content. See Structured for the complete message, including any reasoning or tool calls."
                }
                if message["role"] as? String == "tool" {
                    let payload = resultPayload(readable)
                    let wrapper = payload != readable
                    readable =
                        (try? JSONSerialization.jsonObject(with: Data(payload.utf8))).map(readableObject) ?? payload
                    if wrapper {
                        readable =
                            "[Agent safety wrapper collapsed; complete message in Structured / Source]\n\n" + readable
                    }
                } else if let parsed = try? JSONSerialization.jsonObject(with: Data(readable.utf8)) {
                    readable = pretty(parsed)
                }
                return EventDetail(
                    readable: readable, structured: pretty(message), raw: raw,
                    tree: includeTree ? try? StructuredValue.parse(pretty(message)) : nil)
            }
            return EventDetail(
                readable: event.kind == .request
                    ? requestSummary(payload, continuation: event.continuation)
                        + metricsSummary(event, snapshot: snapshot) : pretty(payload), structured: pretty(payload),
                raw: raw,
                tree: includeTree
                    ? try? StructuredValue.parse(
                        pretty(payload), retainedMessages: event.continuation?.retainedMessages) : nil,
                completionRaw: completionRaw)
        }
        let readable: String
        if event.evidence.generated, let range = raw.range(of: LogGrammar.generatedBodySeparator) {
            readable = String(raw[range.upperBound...])
        } else {
            readable = raw
        }
        var display = readable
        if let start = display.range(of: LogGrammar.reasoningOpen),
            let end = display.range(of: LogGrammar.reasoningClose, range: start.upperBound..<display.endIndex)
        {
            display.replaceSubrange(
                start.lowerBound..<end.upperBound, with: "[Reasoning collapsed — available in Structured and Source]\n")
        }
        return EventDetail(
            readable: display + completionSummary(event.completion), structured: readable, raw: raw,
            tree: includeTree ? try? StructuredValue.parse(readable) : nil, completionRaw: completionRaw)
    }
}
