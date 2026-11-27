import Foundation

struct EvidenceBuilder {
    struct History { var hashes: [String]; var group: Int; var turn: Int }
    var turns: [InspectorTurn] = []
    var histories: [History] = []
    var nextGroup = 1
    var warnings: [String] = []
    var pending: [(turn: Int, event: Int)] = []
    var active: Set<String> = []
    var scheduler: [String: (turn: Int, event: Int)] = [:]
    var calls: [String: [(turn: Int, event: Int)]] = [:]
    var diagnostics: Int? = nil

    mutating func diagnostic(_ r: LogRecord, title: String, note: String = "Observed log record; not automatically attributed to a user turn.") {
        if diagnostics == nil {
            diagnostics = turns.count
            turns.append(InspectorTurn(id: "diagnostics", title: "Log diagnostics", group: 0, observed: r.timestamp, events: []))
        }
        turns[diagnostics!].events.append(InspectorEvent(id: "d\(r.source.offset)", kind: .diagnostic, title: title, summary: LogReader.preview(r.body), timestamp: r.timestamp, note: note, evidence: Evidence(source: r.source)))
    }
    mutating func consume(_ r: LogRecord) throws {
        try Task.checkCancellation()
        if r.body.hasPrefix("Incomplete final record") || r.logger == "unknown" {
            diagnostic(r, title: "Incomplete or unframed record"); warnings.append("Some source content could not be framed as complete records."); return
        }
        if r.logger == "omlx.server", r.body.hasPrefix("Incoming POST /v1/chat/completions — body:") {
            do { try request(r) } catch {
                diagnostic(r, title: "Request could not be decoded")
                warnings.append("At least one request body could not be decoded.")
                // An unparsed incoming request prevents safe temporal linking.
                pending.removeAll()
            }
            return
        }
        if r.logger == "omlx.scheduler", let m = LogReader.captures(#"^Added request (\S+) with (\d+) prompt tokens"#, r.body) {
            if pending.count == 1 && active.isEmpty {
                let p = pending[0]; scheduler[m[0]] = p
                turns[p.turn].events[p.event].requestID = m[0]
                turns[p.turn].events[p.event].note += " Scheduler association inferred from an isolated request sequence; \(m[1]) prompt tokens reported by scheduler."
            } else if !pending.isEmpty {
                warnings.append("Overlapping or ambiguous requests were not paired to scheduler output.")
            }
            pending.removeAll(); active.insert(m[0]); return
        }
        if r.logger == "omlx.scheduler", let m = LogReader.captures(#"^Request (\S+) finished:"#, r.body) { active.remove(m[0]); return }
        if r.logger == "omlx.scheduler", let m = LogReader.captures(#"^Request (\S+) generated text:"#, r.body) {
            let parts = r.body.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false)
            let body = parts.count > 1 ? String(parts[1]) : ""
            let t: Int
            let note: String
            if let p = scheduler[m[0]] {
                t = p.turn; note = "Output and scheduler share an explicit request ID. Association with the incoming request is inferred."
            } else {
                t = turns.count
                turns.append(InspectorTurn(id: "unlinked\(r.source.offset)", title: "Unlinked model output", group: nextGroup, observed: r.timestamp, events: [])); nextGroup += 1
                note = "Observed scheduler output. No unambiguous incoming request association is available."
            }
            turns[t].events.append(InspectorEvent(id: "o\(r.source.offset)", kind: .output, title: "Generated output", summary: LogReader.preview(LogReader.withoutReasoning(body)), timestamp: r.timestamp, note: note, evidence: Evidence(source: r.source, generated: true), requestID: m[0]))
            // Raw syntax indicates intent only. Structured calls from subsequent history are authoritative for IDs.
            if body.contains("<|tool_call>") || body.contains("<tool_call>") {
                turns[t].events[turns[t].events.count - 1].title = "Generated tool-call intent"
                turns[t].events[turns[t].events.count - 1].note += " Raw model syntax; structured calls, if later reported, appear separately. Multiline boundaries follow log-header syntax and cannot disambiguate generated text that perfectly imitates a log header."
            }
            return
        }
        if r.level == "ERROR" || r.level == "WARNING" || r.level == "CRITICAL" {
            diagnostic(r, title: r.level.capitalized)
        }
    }
    mutating func request(_ r: LogRecord) throws {
        let x = try LogReader.json(r)
        guard let messages = x["messages"] as? [[String: Any]], !messages.isEmpty else { throw InspectorError.invalid("Missing messages") }
        let hashes = messages.map(LogReader.fingerprint)
        let candidates = histories.indices.filter { idx in
            let h = histories[idx].hashes
            return h.count < hashes.count && Array(hashes.prefix(h.count)) == h
        }
        let bestLength = candidates.map { histories[$0].hashes.count }.max() ?? 0
        let best = candidates.filter { histories[$0].hashes.count == bestLength }
        let matched = best.count == 1 ? best.first : nil
        let group: Int; var turn: Int; let skip: Int
        if let i = matched {
            group = histories[i].group; turn = histories[i].turn; skip = histories[i].hashes.count
        } else {
            group = nextGroup; nextGroup += 1; skip = 0; turn = -1
        }
        let seenUsers = messages.indices.filter { messages[$0]["role"] as? String == "user" }
        for i in skip..<messages.count {
            let m = messages[i]; let role = m["role"] as? String ?? "unknown"
            let content = LogReader.string(m["content"])
            if role == "system" { continue }
            if role == "user" || turn < 0 {
                let title = role == "user" ? LogReader.preview(content, limit: 140) : "Carried conversation context"
                turn = turns.count
                turns.append(InspectorTurn(id: "t\(r.source.offset)-\(i)", title: title.isEmpty ? "User message without text" : title, group: group, observed: r.timestamp, events: []))
            }
            let historical = skip == 0 && (seenUsers.last.map { i < $0 } ?? false)
            let note = historical ? "Historical context first seen in this request. Original event time is unavailable." : "First observed in this request's message history; original message time is unavailable. Conversation continuity is inferred from exact history prefixes."
            let ref = Evidence(source: r.source, message: i)
            let eid = "m\(r.source.offset)-\(i)"
            if role == "user" {
                turns[turn].events.append(InspectorEvent(id: eid, kind: .user, title: historical ? "Earlier user message" : "User message", summary: LogReader.preview(content), timestamp: r.timestamp, note: note, evidence: ref))
            } else if role == "tool" {
                let toolID = m["tool_call_id"] as? String
                let eligible = toolID.flatMap { calls["\(group):\($0)"] } ?? []
                let linked = eligible.count == 1 ? eligible[0] : nil
                let name = linked.map { turns[$0.turn].events[$0.event].title } ?? "Unmatched tool"
                var event = InspectorEvent(id: eid, kind: .result, title: "\(name) result", summary: LogReader.resultSummary(content), timestamp: r.timestamp, note: note + " This is an agent-reported result, not independent execution telemetry.", evidence: ref, toolID: toolID)
                if let p = linked {
                    event.linkedEvent = turns[p.turn].events[p.event].id
                    turns[p.turn].events[p.event].linkedEvent = eid
                    turns[p.turn].events[p.event].note += " Result matched by explicit tool-call ID within the inferred conversation."
                }
                turns[turn].events.append(event)
            } else if role == "assistant" {
                if let toolCalls = m["tool_calls"] as? [[String: Any]], !toolCalls.isEmpty {
                    for (j,c) in toolCalls.enumerated() {
                        let fn = c["function"] as? [String: Any] ?? [:]
                        let id = c["id"] as? String
                        let event = InspectorEvent(id: "\(eid)c\(j)", kind: .call, title: fn["name"] as? String ?? "Unnamed tool", summary: LogReader.preview(LogReader.string(fn["arguments"])), timestamp: r.timestamp, note: note + " Structured call reported by the agent.", evidence: Evidence(source: r.source, message: i, call: j), toolID: id)
                        if let id { calls["\(group):\(id)", default: []].append((turn, turns[turn].events.count)) }
                        turns[turn].events.append(event)
                    }
                }
                if !content.isEmpty {
                    turns[turn].events.append(InspectorEvent(id: eid, kind: .context, title: "Assistant message in history", summary: LogReader.preview(content), timestamp: r.timestamp, note: note + " May repeat a previously observed generated output.", evidence: ref))
                }
            } else {
                turns[turn].events.append(InspectorEvent(id: eid, kind: .context, title: "\(role.capitalized) message", summary: LogReader.preview(content), timestamp: r.timestamp, note: note, evidence: ref))
            }
        }
        if turn < 0 {
            turn = turns.count; turns.append(InspectorTurn(id: "t\(r.source.offset)", title: "Request without a user turn", group: group, observed: r.timestamp, events: []))
        }
        if let format = x["response_format"] as? [String: Any], let schema = format["json_schema"] as? [String: Any], schema["name"] as? String == "session_title" {
            turns[turn].title = "Session title generation (inferred)"
        }
        let model = x["model"] as? String ?? "Unspecified model"
        let n = turns[turn].requests + 1
        let toolCount = (x["tools"] as? [Any])?.count ?? 0
        let addedMessages = Array(messages.dropFirst(skip))
        let resultMessages = addedMessages.filter { $0["role"] as? String == "tool" }
        let reason: String
        if matched == nil {
            reason = "Starting this turn"
        } else if addedMessages.contains(where: { $0["role"] as? String == "user" }) {
            reason = "Responding to a new user message"
        } else if !resultMessages.isEmpty {
            let names = resultMessages.map { result -> String? in
                guard let id = result["tool_call_id"] as? String else { return nil }
                let matching = messages.flatMap { $0["tool_calls"] as? [[String: Any]] ?? [] }.filter { $0["id"] as? String == id }
                guard matching.count == 1 else { return nil }
                return (matching[0]["function"] as? [String: Any])?["name"] as? String
            }
            if resultMessages.count == 1 {
                reason = "Continuing after \(names[0] ?? "a tool") result"
            } else if let first = names[0], names.allSatisfy({ $0 == first }) {
                reason = "Continuing after \(resultMessages.count) \(first) results"
            } else {
                reason = "Continuing after \(resultMessages.count) tool results"
            }
        } else {
            reason = "Continuing with new conversation context"
        }
        let continuation = RequestContinuation(reason: reason, totalMessages: messages.count, retainedMessages: matched == nil ? nil : skip)
        let event = InspectorEvent(id: "r\(r.source.offset)", kind: .request, title: "Request \(n)", summary: "\(model) · \(messages.count) messages · \(toolCount) tool definitions", timestamp: r.timestamp, note: "Observed incoming request. \(skip) unchanged messages suppressed in the timeline. Complete history, system instructions, reasoning fields, tools, and parameters remain in Structured / Source.", evidence: Evidence(source: r.source), continuation: continuation)
        pending.append((turn, turns[turn].events.count)); turns[turn].events.append(event)
        if let i = matched { histories[i] = History(hashes: hashes, group: group, turn: turn) }
        else { histories.append(History(hashes: hashes, group: group, turn: turn)) }
    }
    mutating func finish() {
        warnings = Array(Set(warnings)).sorted()
        for t in turns.indices {
            for e in turns[t].events.indices where turns[t].events[e].kind == .call && turns[t].events[e].linkedEvent == nil {
                turns[t].events[e].note += " Result not observed or not uniquely matchable."
            }
        }
    }
}
