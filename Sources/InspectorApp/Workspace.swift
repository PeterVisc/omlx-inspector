import SwiftUI
import AppKit
#if SWIFT_PACKAGE
    import InspectorCore
#endif

/// The application's single source of UI state: the open log, its live monitor, selection,
/// search, and persisted preferences.
///
/// File I/O and parsing run off the main actor (in ``LogSession`` and detached tasks); their
/// results are applied here. Each long-running task is cancelled before it is replaced, and
/// results are discarded if their task was cancelled, so stale work never overwrites newer state.
@MainActor @Observable final class Workspace {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        browsingMode = BrowsingMode(rawValue: defaults.string(forKey: "browsingMode") ?? "") ?? .executions
        recordMode = RecordInspectorMode(rawValue: defaults.string(forKey: "recordMode") ?? "") ?? .structured
        appearance = Appearance(rawValue: defaults.string(forKey: "appearance") ?? "") ?? .system
        mode = InspectorMode(rawValue: defaults.string(forKey: "mode") ?? "") ?? .readable
        showContext = defaults.bool(forKey: "showContext")
        filter = EventFilter(rawValue: defaults.string(forKey: "filter") ?? "") ?? .all
        monitoring = defaults.object(forKey: "monitoring") as? Bool ?? true
    }

    /// Cancels both search modes and invalidates their snapshot provenance.
    private func resetSearchState(dismiss: Bool = false) {
        searchTask?.cancel()
        searchTask = nil
        searching = false
        searchResults = nil
        recordSearchResults = nil
        searchError = nil
        searchGeneration = nil
        searchSize = nil
        if dismiss { searchPresented = false }
    }

    private func resetDetail() {
        detailTask?.cancel()
        detailTask = nil
        detail = nil
        detailError = nil
        detailLoading = false
        visibleCharacters = 80000
        completionSource = false
    }

    private func resetSelection() {
        resetDetail()
        remembered = [:]
        turnID = nil
        eventID = nil
        recordID = nil
        timelinePage = 0
        recordPage = 0
    }

    private func enterLiveFollow() {
        following = true
        newEvents = 0
    }

    /// Also used by the test harness to finish without leaving a monitor running.
    func stop() {
        task?.cancel()
        monitorTask?.cancel()
        task = nil
        monitorTask = nil
        monitoredSession = nil
        loading = false
        resetSearchState(dismiss: true)
        resetDetail()
    }

    /// The most recent complete index of the open log.
    var snapshot: LogSnapshot? { didSet { updateDisplay() } }
    /// Set by Clear Display; hides activity that existed when it was captured.
    var displayBoundary: DisplayBoundary? { didSet { updateDisplay() } }
    /// ``snapshot`` with ``displayBoundary`` applied. Views read this one.
    private(set) var displaySnapshot: LogSnapshot?
    private func updateDisplay() {
        displaySnapshot = snapshot.map { displayBoundary?.applying(to: $0) ?? $0 }
        recordLoggers = snapshot?.loggers ?? []
        updateRecords()
    }
    func isDisplayed(_ event: InspectorEvent) -> Bool {
        guard let snapshot else { return false }
        return displayBoundary?.includes(event, generation: snapshot.generation) ?? true
    }
    func clearDisplay() {
        guard let snapshot, !loading, pendingReplacement == nil else { return }
        resetSearchState(dismiss: true)
        resetSelection()
        displayBoundary = DisplayBoundary(snapshot: snapshot)
        recordLevel = .all
        recordLogger = .all
        monitoring = true
        filter = .all
        enterLiveFollow()
    }
    func showHistory() {
        displayBoundary = nil
        following = false
        newEvents = 0
        resetSearchState(dismiss: true)
        if turn == nil {
            turnID = snapshot?.turns.last?.id
            selectTurn()
        }
        if browsingMode == .logRecords {
            if selectedRecord == nil { recordID = filteredRecords.first?.id }
            revealRecordPage()
            selectRecord()
        }
    }
    private func revealHiddenEvent(_ id: String) {
        if let event = snapshot?.turns.lazy.flatMap(\.events).first(where: { $0.id == id }), !isDisplayed(event) {
            showHistory()
        }
    }
    var turnID: String?
    var eventID: String?
    var browsingMode: BrowsingMode {
        didSet {
            defaults.set(browsingMode.rawValue, forKey: "browsingMode")
            following = false
            newEvents = 0
            resetSearchState(dismiss: true)
            if browsingMode == .logRecords {
                inspector = true
                if selectedRecord == nil { recordID = filteredRecords.first?.id }
                selectRecord()
            } else {
                selectEvent()
            }
        }
    }
    var recordID: String?
    var recordMode: RecordInspectorMode {
        didSet { defaults.set(recordMode.rawValue, forKey: "recordMode") }
    }
    var recordLevel: RecordLevel = .all { didSet { recordFilterChanged() } }
    var recordLogger: LoggerFilter = .all { didSet { recordFilterChanged() } }
    private(set) var recordLoggers: [String] = []
    private(set) var filteredRecords = RecordList()
    var recordPage = 0
    var recordNavigation = 0
    var recordSearchResults: RecordSearchResults?
    var relatedNavigation = 0
    var detail: EventDetail?
    var loading = false
    var detailLoading = false
    var error: String?
    var detailError: String?
    var inspector = true
    var showContext: Bool { didSet { savePreferences() } }
    var appearance: Appearance { didSet { savePreferences() } }
    var mode: InspectorMode { didSet { savePreferences() } }
    private(set) var filter: EventFilter { didSet { savePreferences() } }
    var monitoring: Bool { didSet { savePreferences() } }
    /// Whether the selection tracks the newest activity. Independent of ``monitoring``.
    var following = false
    var newEvents = 0
    var monitorStatus = ""
    var recoveryNotice: String?
    var rotatedSources: [URL] = []
    /// A new source generation (after rotation or truncation) waiting for the user to open it
    /// while they browse the previous one.
    var pendingReplacement: LogSnapshot?
    /// Outline expansion and selection, remembered per event or record ID.
    var structuredStates: [String: StructuredViewState] = [:]
    var completionSource = false
    var visibleCharacters = 80000
    var loadSeconds: Double = 0
    var query = ""
    var searchPresented = false
    var searchResults: SearchResults?
    var searching = false
    var searchError: String?
    var searchGeneration: String?
    var searchSize: UInt64?
    var timelinePage = 0
    let pageSize = 200
    private var task: Task<Void, Never>?
    private var detailTask: Task<Void, Never>?
    private var monitorTask: Task<Void, Never>?
    /// The session the live monitor reads. Kept so that monitoring of the log still on screen
    /// can resume when a replacement load is cancelled or fails.
    private var monitoredSession: LogSession?
    private var searchTask: Task<Void, Never>?
    /// The last selected event in each turn, keyed by turn ID.
    private var remembered: [String: String] = [:]
    private var restored = false
    var turn: InspectorTurn? { snapshot?.turns.first { $0.id == turnID } }
    var event: InspectorEvent? { turn?.events.first { $0.id == eventID } }
    var selectedRecord: IndexedLogRecord? { recordID.flatMap { snapshot?.records.record(withID: $0) } }
    var recordPageCount: Int { max(1, (filteredRecords.count + pageSize - 1) / pageSize) }
    var pagedRecords: [IndexedLogRecord] { Array(filteredRecords.dropFirst(recordPage * pageSize).prefix(pageSize)) }
    var recordText: String { recordMode == .source ? detail?.raw ?? "" : detail?.structured ?? "" }
    private func updateRecords() {
        let records = displaySnapshot?.records ?? RecordList()
        // The lazy filter stores its closure, so capture the filter values rather than `self`.
        let level = recordLevel
        let logger = recordLogger
        // Unfiltered is the common case while following; share the snapshot's storage instead of copying it.
        filteredRecords =
            level == .all && logger == .all
            ? records : RecordList(records.lazy.filter { level.includes($0.level) && logger.includes($0.logger) })
        recordPage = min(recordPage, recordPageCount - 1)
    }
    private func recordFilterChanged() {
        resetSearchState(dismiss: true)
        following = false
        recordPage = 0
        updateRecords()
        if recordID.flatMap(filteredRecords.index(ofRecordID:)) == nil {
            recordID = filteredRecords.first?.id
            if browsingMode == .logRecords { selectRecord() }
        }
        revealRecordPage()
        recordNavigation += 1
    }
    var visibleEvents: [InspectorEvent] {
        turn?.events.filter { isDisplayed($0) && (showContext || $0.kind != .context) && filter.includes($0) } ?? []
    }
    var pageCount: Int { max(1, (visibleEvents.count + pageSize - 1) / pageSize) }
    var visibleCycles: [TimelineCycle] {
        let ids = Set(visibleEvents.dropFirst(timelinePage * pageSize).prefix(pageSize).map(\.id))
        return turn?.timelineCycles(showContext: showContext).compactMap { c in
            var c = c
            c.events = c.events.filter { ids.contains($0.id) }
            return c.events.isEmpty ? nil : c
        } ?? []
    }
    var text: String {
        guard let detail else { return "" }
        if mode == .source { return completionSource ? detail.completionRaw ?? detail.raw : detail.raw }
        if mode == .structured { return detail.structured }
        return detail.readable
    }
    func savePreferences() {
        defaults.set(appearance.rawValue, forKey: "appearance")
        defaults.set(mode.rawValue, forKey: "mode")
        defaults.set(showContext, forKey: "showContext")
        defaults.set(filter.rawValue, forKey: "filter")
        defaults.set(monitoring, forKey: "monitoring")
    }
    func restore() {
        guard !restored else { return }
        restored = true
        if let path = defaults.string(forKey: "lastSource"), FileManager.default.fileExists(atPath: path) {
            load(URL(fileURLWithPath: path), restoring: true)
        }
    }
    func open() {
        let panel = NSOpenPanel()
        panel.title = "Open an oMLX log"
        panel.message = "The source is read-only. Monitoring reads new records while this app is open."
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.directoryURL =
            snapshot?.url.deletingLastPathComponent()
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent(".omlx/logs")
        if panel.runModal() == .OK, let url = panel.url { load(url) }
    }
    func load(_ url: URL, restoring: Bool = false) {
        task?.cancel()
        monitorTask?.cancel()
        resetDetail()
        resetSearchState(dismiss: true)
        loading = true
        error = nil
        following = false
        pendingReplacement = nil
        recoveryNotice = nil
        monitorStatus = "Indexing…"
        newEvents = 0
        let newSession = LogSession(url: url)
        task = Task {
            let start = Date()
            do {
                guard let update = try await newSession.refresh(), !Task.isCancelled else { return }
                displayBoundary = nil
                snapshot = update.snapshot
                remembered = [:]
                structuredStates = [:]
                detail = nil
                eventID = nil
                searchResults = nil
                recordSearchResults = nil
                timelinePage = 0
                recordPage = 0
                recordID = filteredRecords.first?.id
                if restoring, defaults.string(forKey: "recordInode") == String(update.snapshot.inode),
                    let saved = defaults.string(forKey: "selectedRecord"),
                    let record = filteredRecords.first(where: {
                        $0.id == saved && $0.source.digest == defaults.string(forKey: "recordDigest")
                    })
                {
                    recordID = record.id
                }
                if restoring,
                    defaults.string(forKey: "selectedInode") == String(update.snapshot.inode),
                    let saved = defaults.string(forKey: "selectedEvent"),
                    let turn = update.snapshot.turns.first(where: {
                        $0.events.contains(where: {
                            $0.id == saved && $0.evidence.source.digest == defaults.string(forKey: "selectedDigest")
                        })
                    })
                {
                    remembered[turn.id] = saved
                    turnID = turn.id
                } else {
                    turnID =
                        update.snapshot.turns.first(where: { $0.requestCount > 1 })?.id
                        ?? update.snapshot.turns.first?.id
                }
                loadSeconds = Date().timeIntervalSince(start)
                loading = false
                selectTurn()
                if browsingMode == .logRecords {
                    revealRecordPage()
                    selectRecord()
                }
                defaults.set(url.path, forKey: "lastSource")
                monitorStatus = "Up to date"
                startMonitoring(newSession)
            } catch {
                guard !Task.isCancelled else { return }
                var message = error.localizedDescription
                if case InspectorError.recordTooLarge = error, snapshot != nil {
                    message += " The previously displayed snapshot remains available."
                }
                self.error = message
                loading = false
                monitorStatus = "Indexing stopped"
                resumeMonitoringAfterInterruptedLoad()
            }
        }
    }
    func cancel() {
        guard loading else { return }
        task?.cancel()
        loading = false
        resumeMonitoringAfterInterruptedLoad()
    }
    /// `load(_:)` stops the monitor before indexing. If that load never replaces the snapshot,
    /// resume monitoring the log that is still displayed, so "Monitoring" stays true.
    private func resumeMonitoringAfterInterruptedLoad() {
        guard snapshot != nil, let monitoredSession else { return }
        monitorStatus = "Up to date"
        startMonitoring(monitoredSession)
    }
    private func startMonitoring(_ current: LogSession) {
        monitorTask?.cancel()
        monitoredSession = current
        monitorTask = Task { [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
                guard let self else { return }
                guard self.monitoring else { continue }
                do {
                    let update = try await current.refresh()
                    guard !Task.isCancelled else { return }
                    self.monitorStatus = "Up to date"
                    if let update { self.apply(update) }
                } catch {
                    guard !Task.isCancelled else { return }
                    if case InspectorError.recordTooLarge = error {
                        self.monitoring = false
                        self.monitorStatus = error.localizedDescription
                    } else {
                        self.monitorStatus = "Waiting for source · " + error.localizedDescription
                    }
                }
            }
        }
    }
    private func apply(_ update: IndexUpdate) {
        if pendingReplacement != nil {
            pendingReplacement = update.snapshot
            return
        }
        if update.reset {
            recoveryNotice = update.recovery
            if let old = snapshot {
                let directory = old.url.deletingLastPathComponent()
                if let files = try? FileManager.default.contentsOfDirectory(
                    at: directory, includingPropertiesForKeys: nil),
                    let rotated = files.first(where: { candidate in
                        guard candidate != old.url,
                            let attrs = try? FileManager.default.attributesOfItem(atPath: candidate.path)
                        else { return false }
                        return (attrs[.systemFileNumber] as? NSNumber)?.uint64Value == old.inode
                    })
                {
                    var archived = old
                    archived.url = rotated
                    snapshot = archived
                    if !rotatedSources.contains(rotated) { rotatedSources.append(rotated) }
                }
            }
            if !following {
                pendingReplacement = update.snapshot
                return
            }
            adopt(update.snapshot)
            followLatest()
            return
        }
        let oldEvent = event
        let oldRecord = selectedRecord
        let oldCount =
            browsingMode == .logRecords
            ? displaySnapshot?.records.count ?? 0 : displaySnapshot?.turns.reduce(0, { $0 + $1.events.count }) ?? 0
        snapshot = update.snapshot
        let newCount =
            browsingMode == .logRecords
            ? displaySnapshot?.records.count ?? 0 : displaySnapshot?.turns.reduce(0, { $0 + $1.events.count }) ?? 0
        newEvents += max(0, newCount - oldCount)
        if following {
            followLatest()
        } else if browsingMode == .logRecords {
            if selectedRecord?.source != oldRecord?.source { selectRecord() }
        } else if event == nil, let turn {
            eventID = turn.events.last?.id
            selectEvent()
        } else if event?.evidence != oldEvent?.evidence || event?.metrics != oldEvent?.metrics
            || event?.completion != oldEvent?.completion || event?.linkedEvent != oldEvent?.linkedEvent
        {
            selectEvent()
        }
    }
    private func adopt(_ next: LogSnapshot) {
        displayBoundary = nil
        snapshot = next
        pendingReplacement = nil
        remembered = [:]
        structuredStates = [:]
        resetSearchState(dismiss: true)
        resetSelection()
        turnID = next.turns.last?.id
        eventID = nil
        timelinePage = 0
        selectTurn()
        recordID = filteredRecords.first?.id
        recordPage = 0
        if browsingMode == .logRecords { selectRecord() }
    }
    func openCurrentGeneration() {
        guard let next = pendingReplacement else { return }
        adopt(next)
        recoveryNotice = nil
    }
    func setFilter(_ category: EventFilter) {
        following = false
        filter = category
        timelinePage = 0
    }
    func followLatest() {
        if pendingReplacement != nil { openCurrentGeneration() }
        if browsingMode == .logRecords {
            recordLevel = .all
            recordLogger = .all
            enterLiveFollow()
            recordID = filteredRecords.last?.id
            revealRecordPage()
            recordNavigation += 1
            selectRecord()
            return
        }
        filter = .all
        enterLiveFollow()
        timelinePage = 0
        // The newest event is the last one from the furthest record. One request record yields
        // several events (the messages it carried, then the request itself), in that order.
        var latest: (turnID: String, event: InspectorEvent)?
        for turn in displaySnapshot?.turns ?? [] {
            for event in turn.events
            where event.evidence.source.offset >= latest?.event.evidence.source.offset ?? 0 {
                latest = (turn.id, event)
            }
        }
        guard let latest else { return }
        remembered[latest.turnID] = latest.event.id
        turnID = latest.turnID
        eventID = latest.event.id
        revealPage()
        relatedNavigation += 1
        selectEvent()
    }
    func selectTurn() {
        guard let turn else {
            eventID = nil
            return
        }
        eventID = remembered[turn.id] ?? visibleEvents.first?.id ?? turn.events.first?.id
        revealPage()
        selectEvent()
    }
    func clickEvent(_ event: InspectorEvent) {
        following = false
        eventID = event.id
    }
    func revealPage() {
        if let index = visibleEvents.firstIndex(where: { $0.id == eventID }) {
            timelinePage = index / pageSize
        } else {
            timelinePage = 0
        }
    }
    func selectEvent() {
        guard browsingMode == .executions else { return }
        resetDetail()
        guard let event, let snapshot else {
            detailLoading = false
            return
        }
        if let turnID { remembered[turnID] = event.id }
        defaults.set(event.id, forKey: "selectedEvent")
        defaults.set(String(snapshot.inode), forKey: "selectedInode")
        defaults.set(event.evidence.source.digest, forKey: "selectedDigest")
        detailLoading = true
        detailTask = Task {
            do {
                let worker = Task.detached(priority: .userInitiated) { try LogReader.detail(event, snapshot: snapshot) }
                let value = try await withTaskCancellationHandler {
                    try await worker.value
                } onCancel: {
                    worker.cancel()
                }
                guard !Task.isCancelled else { return }
                if structuredStates[event.id] == nil { structuredStates[event.id] = StructuredViewState() }
                detail = value
                detailLoading = false
            } catch {
                guard !Task.isCancelled else { return }
                detailError = error.localizedDescription
                detailLoading = false
            }
        }
    }
    func related() {
        guard let id = event?.linkedEvent, let t = snapshot?.turns.first(where: { $0.events.contains { $0.id == id } })
        else { return }
        revealHiddenEvent(id)
        following = false
        filter = .all
        remembered[t.id] = id
        turnID = t.id
        eventID = id
        revealPage()
        relatedNavigation += 1
        selectEvent()
    }
    func previousRequest() {
        guard let id = event?.metrics?.previousRequest,
            let t = snapshot?.turns.first(where: { $0.events.contains { $0.id == id } })
        else { return }
        revealHiddenEvent(id)
        following = false
        filter = .all
        remembered[t.id] = id
        turnID = t.id
        eventID = id
        revealPage()
        relatedNavigation += 1
        selectEvent()
    }
    func runSearch() {
        resetSearchState()
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let snapshot = displaySnapshot, !text.isEmpty else {
            searching = false
            return
        }
        searching = true
        following = false
        searchGeneration = snapshot.generation
        searchSize = snapshot.size
        if browsingMode == .logRecords {
            let records = filteredRecords
            searchTask = Task {
                do {
                    try await Task.sleep(for: .milliseconds(300))
                    let worker = Task.detached(priority: .userInitiated) {
                        try LogReader.searchRecords(text, snapshot: snapshot, records: records)
                    }
                    let results = try await withTaskCancellationHandler {
                        try await worker.value
                    } onCancel: {
                        worker.cancel()
                    }
                    guard !Task.isCancelled else { return }
                    recordSearchResults = results
                    searching = false
                } catch {
                    guard !Task.isCancelled else { return }
                    searchError = error.localizedDescription
                    searching = false
                }
            }
            return
        }
        searchTask = Task {
            do {
                try await Task.sleep(for: .milliseconds(300))
                let worker = Task.detached(priority: .userInitiated) { try LogReader.search(text, snapshot: snapshot) }
                let results = try await withTaskCancellationHandler {
                    try await worker.value
                } onCancel: {
                    worker.cancel()
                }
                guard !Task.isCancelled else { return }
                searchResults = results
                searching = false
            } catch {
                guard !Task.isCancelled else { return }
                searchError = error.localizedDescription
                searching = false
            }
        }
    }
    func navigate(_ hit: SearchHit) {
        guard searchGeneration == snapshot?.generation else {
            searchError = "The source changed. Search again before opening a result."
            return
        }
        following = false
        filter = .all
        if hit.event.kind == .context { showContext = true }
        remembered[hit.turnID] = hit.event.id
        turnID = hit.turnID
        eventID = hit.event.id
        revealPage()
        relatedNavigation += 1
        searchPresented = false
        selectEvent()
    }
    func copy() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
    func selectRecord() {
        guard browsingMode == .logRecords else { return }
        resetDetail()
        guard let record = selectedRecord, let snapshot else {
            detailLoading = false
            return
        }
        defaults.set(record.id, forKey: "selectedRecord")
        defaults.set(String(snapshot.inode), forKey: "recordInode")
        defaults.set(record.source.digest, forKey: "recordDigest")
        detailLoading = true
        detailTask = Task {
            do {
                let worker = Task.detached(priority: .userInitiated) {
                    try LogReader.detail(record, snapshot: snapshot)
                }
                let value = try await withTaskCancellationHandler {
                    try await worker.value
                } onCancel: {
                    worker.cancel()
                }
                guard !Task.isCancelled else { return }
                if structuredStates[record.id] == nil { structuredStates[record.id] = StructuredViewState() }
                detail = value
                detailLoading = false
            } catch {
                guard !Task.isCancelled else { return }
                detailError = error.localizedDescription
                detailLoading = false
            }
        }
    }
    func revealRecordPage() {
        if let index = recordID.flatMap(filteredRecords.index(ofRecordID:)) {
            recordPage = index / pageSize
        } else {
            recordPage = 0
        }
    }
    func viewLogRecord(completion: Bool = false) {
        guard let event, let snapshot, let record = snapshot.record(containing: event, completion: completion) else {
            return
        }
        if displayBoundary?.includes(record, generation: snapshot.generation) == false { showHistory() }
        recordLevel = .all
        recordLogger = .all
        browsingMode = .logRecords
        inspector = true
        recordID = record.id
        revealRecordPage()
        recordNavigation += 1
        selectRecord()
    }
    func navigateRecord(_ hit: RecordSearchHit) {
        guard searchGeneration == snapshot?.generation else {
            searchError = "The source changed. Search again before opening a result."
            return
        }
        following = false
        recordID = hit.record.id
        revealRecordPage()
        recordNavigation += 1
        searchPresented = false
        selectRecord()
    }
    func copyRecord() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(recordText, forType: .string)
    }
}
