import Foundation
import CryptoKit

/// One framed log record: a header line plus any continuation lines, before interpretation.
struct LogRecord: Sendable {
    var source: SourceRef
    var timestamp: String
    var logger: String
    var level: String
    var body: String
    var context: String = "-"
}

/// Reading, verification, and presentation helpers for oMLX logs.
///
/// Indexing itself lives in ``LogIndex``; `LogReader` turns indexed references back into
/// verified source text and readable detail.
public enum LogReader {
    /// The largest single record, in bytes, that will be indexed.
    static let maximumRecord = 64 * 1024 * 1024
    /// Compiled once; matches the first line of every framed record.
    static let header = try! NSRegularExpression(
        pattern:
            LogGrammar.header.regex!
    )
    /// The capture groups of the first match of `pattern` in `value`, or `nil` if it does not match.
    static func captures(_ pattern: String, _ value: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
            let match = regex.firstMatch(in: value, range: NSRange(value.startIndex..., in: value))
        else { return nil }
        return (1..<match.numberOfRanges).map { Range(match.range(at: $0), in: value).map { String(value[$0]) } ?? "" }
    }
    /// Size, inode, and modification date of a regular file.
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
    /// The JSON request body that follows the request separator in an incoming-request record.
    static func json(_ record: LogRecord) throws -> [String: Any] {
        guard let range = record.body.range(of: LogGrammar.requestBodySeparator),
            let object = try JSONSerialization.jsonObject(with: Data(record.body[range.upperBound...].utf8))
                as? [String: Any]
        else { throw InspectorError.invalid("Unsupported request body") }
        return object
    }
    /// A JSON value as display text: strings verbatim, `null` as empty, everything else pretty-printed.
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
    /// A single-line preview with runs of whitespace collapsed.
    static func preview(_ text: String, limit: Int = 180) -> String {
        String(text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ").prefix(limit))
    }
    /// The payload inside an agent's `<untrusted_tool_result>` safety wrapper, or `content` unchanged.
    static func resultPayload(_ content: String) -> String {
        if content.hasPrefix(LogGrammar.resultWrapperOpen),
            let end = content.range(of: LogGrammar.resultWrapperClose, options: .backwards),
            let start = content.range(of: LogGrammar.resultWrapperSeparator), start.upperBound < end.lowerBound
        {
            return String(content[start.upperBound..<end.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return content
    }
    /// A one-line summary of a tool result. Reported failures are labeled, but they are the
    /// agent's report, not independent evidence.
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
    /// Objects with multi-line string values as `key:` blocks; anything else pretty-printed.
    static func readableObject(_ value: Any) -> String {
        guard let entries = value as? [String: Any],
            entries.values.contains(where: { ($0 as? String)?.contains("\n") == true })
        else { return pretty(value) }
        return entries.keys.sorted().map { key in key + ":\n" + string(entries[key]) }.joined(separator: "\n\n")
    }
    /// `text` with its first `<think>…</think>` block removed.
    static func withoutReasoning(_ text: String) -> String {
        var result = text
        if let start = result.range(of: LogGrammar.reasoningOpen),
            let end = result.range(of: LogGrammar.reasoningClose, range: start.upperBound..<result.endIndex)
        {
            result.removeSubrange(start.lowerBound..<end.upperBound)
        }
        return result
    }
    /// A SHA-256 fingerprint of sorted-key JSON. Used to compare message histories, so it must
    /// always be computed from the original decoded values.
    static func fingerprint(_ value: Any) -> String {
        let data =
            (try? JSONSerialization.data(withJSONObject: value, options: [.sortedKeys, .fragmentsAllowed])) ?? Data()
        return SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
    /// Indexes a complete log once, without monitoring.
    public static func load(_ url: URL) throws -> LogSnapshot {
        var index = LogIndex(url: url)
        guard let update = try index.refresh() else { throw InspectorError.invalid("Unable to index source.") }
        return update.snapshot
    }
    /// Reads a record's bytes from disk, refusing them if the file was replaced or the bytes no
    /// longer match the digest captured at indexing time.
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
    /// The Readable, Structured, and Source representations of an event, read and verified from disk.
    ///
    /// - Parameter includeTree: Whether to build the ``StructuredValue`` outline. Search skips it.
    public static func detail(_ event: InspectorEvent, snapshot: LogSnapshot, includeTree: Bool = true) throws
        -> EventDetail
    {
        try Task.checkCancellation()
        let raw = try sourceText(event.evidence.source, snapshot: snapshot)
        let completionRaw = try event.completion.map { try sourceText($0.source, snapshot: snapshot) }
        // Generated text is model output; it may legitimately contain the request separator.
        if !event.evidence.generated, let range = raw.range(of: LogGrammar.requestBodySeparator),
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
