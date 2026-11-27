# oMLX Inspector

## Product Requirements and Implementation Specification

**Version:** 1.0 — Proposed Implementation Baseline  
**Status:** Ready for Work planning review  
**Target platform:** macOS 27.x, Apple Silicon  
**Primary development and test machine:** Mac Studio M5 Ultra  
**Implementation:** Native Swift application

---

# 1. Project Overview

## 1.1 Purpose

Build a polished, native macOS application for observing, navigating, and diagnosing interactions between AI agents and a local oMLX inference server.

The initial target is Hermes Agent, but the architecture should not unnecessarily preclude supporting other OpenAI-compatible agents in the future.

The application transforms verbose, repetitive inference logs into a coherent execution history that allows a developer to understand what happened during an agent interaction.

The product is called **oMLX Inspector**.

## 1.2 Primary Objective

Make it substantially easier to diagnose agent behavior.

The inspector should answer questions such as:

- What did the user ask?
- What requests did Hermes send to oMLX?
- What context did the model receive?
- What did the model generate?
- Which tools did the model request?
- Which tools actually executed?
- What arguments were supplied?
- What results or errors were returned?
- How did the model respond to those results?
- Where did an execution begin to go wrong?

The application must preserve access to the original evidence while presenting a concise, readable interpretation of the execution.

## 1.3 Product Philosophy

**This is a professional diagnostic instrument, not a graphical log-file viewer.**

Its most important qualities are:

1. Exceptional usability.
2. Attractive, polished native presentation.
3. Accurate representation of observed events.
4. Fast navigation through complicated executions.
5. Easy access to complete underlying information.
6. Reliable handling of large, growing logs.
7. Minimal operational footprint.
8. No interference with the software being observed.

The user is an experienced systems software engineer. The application should favor technical precision, direct access to information, predictable behavior, and efficient interaction over introductory explanations or elaborate visual decoration.

---

# 2. Platform and Architecture

## 2.1 Native macOS Application

The application must be a genuine native macOS `.app`.

Preferred technology:

- Swift as the primary language.
- SwiftUI for the application shell and conventional interface elements.
- AppKit selectively where it provides better performance, control, or usability.
- Foundation and native macOS facilities for JSON parsing, file I/O, concurrency, and filesystem monitoring.

The user should be able to launch the application normally from Finder or the Dock.

## 2.2 Architectural Simplicity

Prefer a single-process application.

The production application should not require:

- A web browser.
- A local web server.
- Python.
- Node.js.
- React or another web UI framework.
- A database server.
- Privileged helper processes.
- Changes to Hermes or oMLX.

Use external libraries only when they offer a clear, measurable advantage.

## 2.3 Storage

The native oMLX log files are the authoritative source data.

Initially, favor:

- Incremental file reading.
- An in-memory model of relevant events.
- Lightweight file-offset indexing as necessary.
- On-demand loading of detailed content.

**Do not introduce SQLite or another persistent database without first demonstrating that simpler approaches are inadequate.**

The eventual full application must handle very large logs efficiently, but the initial MVP need not implement a complete indexing subsystem.

## 2.4 Operational Isolation

The application must be strictly read-only with respect to the observed environment.

It must never:

- Alter, truncate, rename, or rotate an oMLX log.
- Change oMLX or Hermes configuration.
- Submit inference requests.
- Execute model-generated tool calls.
- Change the agent's conversation state.
- Install background agents or privileged services without explicit authorization.

The existing command-line log formatter is a separate utility and is outside this project's scope.

It must not be modified or treated as an implementation dependency.

---

# 3. Source Data and Event Model

## 3.1 Native Logs

The initial source is the native oMLX server log, including its TRACE records.

Work will have access to the actual logs on the development machine.

**Inspect the real log format before finalizing parsing assumptions.**

Use existing log data during development and testing. Do not modify or reorganize the original files.

The logs will continue growing during normal operation.

## 3.2 Logical Event Types

The application should distinguish:

- Log source.
- Conversation/session, where identifiable.
- User turn.
- Inference request.
- Model-generated output.
- Tool-call request.
- Tool execution result.
- Relevant diagnostic error or warning.
- Context or request-parameter change.

A user turn can contain multiple inference requests, tool calls, and tool results.

These relationships are fundamental to the application's information model.

## 3.3 Event Correlation

Use explicit identifiers wherever available.

Potential correlation data includes:

- Inference request IDs.
- Tool-call IDs.
- Conversation message histories.
- Message roles.
- Request and response ordering.
- Timestamps.

Do not assume that adjacent events necessarily belong to the same session or request.

If a relationship cannot be proven from available records, distinguish inferred correlation from confirmed correlation.

## 3.4 Evidence Integrity

The inspector must distinguish between:

**Observed facts:** Information actually present in the log.

**Derived information:** Counts, differences, durations, and other calculations based on observed facts.

**Inferred information:** Relationships or interpretations that cannot be established conclusively.

Never fabricate missing identifiers, context lengths, timestamps, or tool results.

The user must be able to inspect the complete available source content behind any summarized event.

---

# 4. User Experience and Visual Design

## 4.1 Design Standard

The application should look and behave like a polished, contemporary macOS developer tool.

Visual quality and usability are explicit product requirements.

Desired qualities include:

- Excellent typography.
- Restrained, purposeful color.
- Clear information hierarchy.
- Comfortable but efficient information density.
- Native macOS interaction conventions.
- Consistent spacing and alignment.
- Readable code and JSON.
- Smooth scrolling.
- Predictable selection and navigation.
- Dark and light appearance support.

Avoid visual clutter, gratuitous animation, excessive nesting, and large blocks of repeated information.

## 4.2 Work's Design Latitude

**Work is explicitly encouraged to exercise independent product-design judgment.**

A three-pane layout—navigation, execution timeline, inspector—is an initial concept, not a mandatory implementation.

Work may propose a different arrangement if it offers better usability.

The specification establishes what users must be able to accomplish, not the precise location, size, or appearance of every control.

Work should consider the strengths and limitations of native SwiftUI and AppKit rather than forcing a predefined web-style layout onto macOS.

A visually attractive but functionally awkward interface will not be considered acceptable.

## 4.3 Primary Workflow

The expected user workflow is:

1. Launch the inspector.
2. Open or select an oMLX log.
3. Navigate to a particular user turn.
4. Review the chronological execution.
5. Select an inference request or tool call.
6. Inspect its arguments, results, generated output, and related context.
7. Move easily between adjacent events.
8. Return to the overall timeline without losing one's place.

The interface should make this workflow natural and fast.

## 4.4 Progressive Disclosure

The normal view must emphasize concise event summaries.

Detailed content should appear on demand.

For example, a tool event might initially show:

- Tool name.
- Time.
- Argument summary.
- Result status.

Selecting it should provide:

- Complete arguments.
- Tool-call identifier.
- Full returned data.
- Any errors.
- Related inference information.

Large outputs should not overwhelm the central execution view.

## 4.5 Repeated Conversation History

Hermes frequently resends the full conversation history in successive inference requests.

The UI should avoid displaying that unchanged history repeatedly by default.

The eventual application should support a conversation-delta view emphasizing newly introduced messages and changes.

Complete original requests must remain accessible.

Repeated identical system prompts should normally be collapsed.

## 4.6 Navigation

The interface should support efficient mouse, trackpad, and keyboard interaction.

Important capabilities include:

- Selecting events.
- Expanding and collapsing details.
- Navigating between user turns.
- Navigating between tool calls.
- Finding errors.
- Copying text and structured data.
- Maintaining scroll and selection state.

Native menus and keyboard shortcuts should be used appropriately.

---

# 5. Functional Requirements for the Complete Application

This section defines the intended final product.

**These are not all requirements for the initial MVP.**

## 5.1 Historical Inspection

Open existing oMLX logs and reconstruct their execution history.

Support efficient navigation through historical conversations.

## 5.2 Live Monitoring

Monitor newly appended log content without restarting or refreshing the application.

Reading must be incremental and read-only.

The inspector should continue operating when oMLX is idle or stopped.

## 5.3 Follow Mode

When following live activity, the timeline automatically displays the latest events.

Scrolling away from the latest activity should pause automatic scrolling.

A clear Return to Live control should restore it.

Incoming events must not disturb a user investigating historical activity.

## 5.4 Structured Inspection

Provide readable views of:

- System and user messages.
- Assistant messages.
- Model-generated outputs.
- Tool names and arguments.
- Tool results.
- Request parameters.
- Available tool definitions.
- Relevant inference identifiers.

Support both structured and raw representations.

## 5.5 Filtering

Allow users to control which categories of information are visible.

Candidate filters include:

- User messages.
- System messages.
- Model output.
- Tool calls.
- Tool results.
- Errors and warnings.
- Request parameters.
- Tool definitions.
- Context information.

Filtering must not discard underlying source data.

## 5.6 Search

Search across messages, tool calls, results, identifiers, URLs, and errors.

Search results must link directly to the relevant event.

## 5.7 Context Analysis

Display context length when trustworthy information is available.

Show meaningful changes between successive requests.

Potential diagnostics include:

- Input context length.
- Context growth.
- Added messages.
- Added tool results.
- Changes to system instructions.
- Changes to available tools.
- Apparent context truncation or compaction.

Measured values and estimates must be clearly differentiated.

## 5.8 Execution Metrics

Focus on agent behavior rather than inference throughput.

Useful metrics include:

- User turns.
- Inference requests per turn.
- Tool-call counts.
- Tool errors.
- Repeated tool calls.
- Request durations.
- Context growth.

Prompt-processing speed and token-generation speed are not priorities. oMLX already provides those measurements.

## 5.9 Large-Log Support

The complete application must handle logs growing to multiple gigabytes.

It must not require loading the entire log into memory.

Historical navigation and live monitoring must coexist without making the interface unresponsive.

## 5.10 Recovery

Handle:

- Partial records.
- Malformed records.
- Log rotation.
- File replacement.
- File truncation.
- Temporary file unavailability.
- Interrupted monitoring.
- Application restart.

A parsing error should not prevent inspection of otherwise valid records.

---

# 6. Phase 1 — Native UX MVP

## 6.1 Purpose

**The first milestone exists primarily to validate the application's user experience and visual design.**

It is not intended to implement the complete product.

The MVP must be sufficiently functional to evaluate real interaction patterns, rather than simply displaying a collection of static mockups.

Its implementation should be reusable for subsequent development.

## 6.2 Required MVP Capabilities

The MVP must:

1. Build and launch as a genuine native macOS application.
2. Open and read an existing native oMLX log.
3. Display actual user turns and inference activity from the log.
4. Present a coherent chronological execution view.
5. Distinguish user messages, inference requests, model output, tool calls, and tool results.
6. Support selection of individual events.
7. Show complete available details for a selected event.
8. Provide readable presentation of text and JSON.
9. Support basic expansion and collapse of information.
10. Support navigation with mouse, trackpad, and keyboard.
11. Provide a polished native appearance.
12. Support dark and light modes.
13. Remain responsive when displaying a representative complicated execution.

Work may implement a limited historical parser sufficient to demonstrate these behaviors.

Real source data is required, but comprehensive log-format coverage is not.

## 6.3 Explicitly Deferred from MVP

The MVP does **not** need:

- Live log following.
- Full historical indexing.
- Multi-gigabyte performance optimization.
- Comprehensive search.
- Comprehensive filters.
- Complete context analytics.
- Full log rotation recovery.
- Persistent user settings.
- Advanced diagnostics.
- Automatic anomaly detection.
- Export facilities.

Work may include minor supporting functionality where beneficial, but must not let deferred features delay the UX milestone.

## 6.4 MVP Design Freedom

Work should choose the interface architecture it believes best satisfies the user's needs.

It should favor a concise, attractive, efficient interface rather than implementing every possible display control.

Alternative layouts and interaction designs are welcome.

Work should explain significant design choices in the implementation plan.

## 6.5 MVP Acceptance Criteria

The user must be able to launch and interact with the application personally.

The review will consider:

- Visual quality.
- Overall usability.
- Information density.
- Clarity of event hierarchy.
- Scrolling and responsiveness.
- Navigation.
- Selection behavior.
- Presentation of large arguments and results.
- Handling of repeated conversation history.
- Effectiveness of the detailed inspector.
- Suitability for prolonged diagnostic use.

**The MVP is not approved merely because it builds successfully or displays correct data.**

User approval of the look, feel, and interaction model is required.

## 6.6 Approval Gate

After Work delivers the MVP, development pauses for user evaluation.

The user may request changes to layout, interaction, typography, navigation, or visual presentation.

Those changes should be incorporated before the complete application is implemented.

**Do not begin Phase 2 without explicit user approval.**

---

# 7. Phase 2 — Complete Functionality

After approval of the MVP, extend the application with:

- Full incremental log parsing.
- Live monitoring.
- Historical and live coexistence.
- Search.
- Filtering.
- Conversation-delta analysis.
- Context metrics.
- Large-log indexing.
- Robust event correlation.
- Log rotation and recovery.
- Preference persistence.
- Comprehensive automated tests.

Preserve the approved interaction model unless changes are discussed and authorized.

The resulting application should be suitable for regular diagnostic use.

---

# 8. Phase 3 — Verification and Polish

Test the complete application with actual Hermes/oMLX logs and ongoing activity.

Verify:

- Event reconstruction accuracy.
- Correlation of calls and results.
- Historical navigation.
- Live monitoring.
- Correct treatment of repeated histories.
- Efficient memory and CPU usage.
- Responsiveness with large source files.
- Recovery from interrupted logging.
- Read-only behavior.
- Keyboard and accessibility behavior.
- Visual consistency and usability.

Deliver a working application with build instructions, operating instructions, tests, and source code.

---

# 9. Engineering Quality Requirements

## 9.1 Code Quality

The implementation should be conventional, readable, and maintainable Swift.

Favor clear separation between:

- Log input.
- Parsing.
- Event correlation.
- Application state.
- User-interface presentation.

Avoid speculative frameworks, unnecessary abstraction, and premature generalization.

## 9.2 Testing

Provide automated tests for parsing and event correlation as these capabilities mature.

Use actual captured log records as test fixtures where appropriate, while preventing sensitive content from being committed to source control.

## 9.3 Responsiveness

File I/O and parsing must not block the main UI thread.

Large content should be loaded or rendered on demand.

Use AppKit selectively if SwiftUI controls prove inadequate for high-density or large-data presentation.

## 9.4 Project Organization

Use an ordinary source-controlled Swift project.

Provide repeatable builds and clear documentation.

Do not create unrelated infrastructure or modify existing local AI applications.

## 9.5 Security

Treat all log content as untrusted data.

Do not execute code appearing in logs.

Do not transmit source data externally.

Prevent accidental inclusion of sensitive log content in repositories or diagnostic reports.

---

# 10. Instructions for ChatGPT Work

## 10.1 First Assignment: Planning Only

**Do not begin implementation during the initial Work assignment.**

First inspect the relevant development environment and native oMLX logs.

Determine:

- Available Swift and macOS development tools.
- Practical project and build configuration.
- Actual oMLX log structure.
- Available identifiers for correlating requests, outputs, and tool results.
- The smallest useful parsing subset for the MVP.
- Proposed application architecture.
- Proposed UI and interaction approach.
- Likely technical risks.
- Testing strategy.
- MVP implementation sequence.

Produce a concise but substantive implementation plan.

The plan should identify concrete deliverables, acceptance tests, dependencies, uncertainties, and decisions requiring user input.

Where possible, resolve technical uncertainties through read-only inspection rather than speculation.

Do not modify Hermes, oMLX, existing logs, or unrelated software.

## 10.2 Planning Approval Gate

Present the plan to the user for review.

Wait for explicit approval before beginning implementation.

Do not treat approval of this specification as authorization to write code.

## 10.3 Second Assignment: Execute Approved MVP Plan

Once approved, Work should execute the MVP plan as autonomously as practical.

Work should:

- Make routine implementation decisions independently.
- Avoid unnecessary requests for supervision.
- Build and test the application.
- Correct problems discovered during implementation.
- Exercise the interface against actual log data.
- Provide a usable, launchable build.
- Report completed functionality and known limitations.

Ask for user involvement only when authorization, a material design decision, or an external dependency genuinely requires it.

Do not silently expand the scope beyond the approved MVP.

## 10.4 MVP Delivery

Deliver:

- Native macOS application.
- Source project.
- Repeatable build instructions.
- Brief usage instructions.
- Verification results.
- Known limitations.
- Explanation of significant UI design decisions.

The application must be runnable by the user for direct evaluation.

**Do not proceed automatically to Phase 2.**

---

# 11. Explicit Project Decisions

The following decisions are settled:

| Area | Decision |
| --- | --- |
| Product | oMLX Inspector |
| Target | macOS on Apple Silicon |
| Application form | Native `.app` |
| Primary language | Swift |
| UI technology | SwiftUI, with selective AppKit |
| Operational model | Local, read-only |
| Source data | Native oMLX logs |
| Database | Not required initially |
| Existing formatter | Completely outside scope |
| Primary emphasis | Agent execution and behavior |
| Inference speed metrics | Low priority |
| UI design | Work has substantial latitude |
| First milestone | Focused, functional UX MVP |
| First Work assignment | Environment review and implementation plan only |
| Implementation authorization | Explicit user approval required |
| Full application authorization | Separate approval after MVP evaluation |

---

# 12. Definition of Success

The application succeeds when a developer can open a complicated agent execution, understand the sequence of model requests and tool interactions almost immediately, identify suspicious behavior, and investigate the precise underlying evidence without struggling through repetitive log output.

The user should find the application attractive, intuitive, and enjoyable to use.

The final product should feel like a carefully designed native macOS diagnostic instrument, not a log viewer with a graphical interface attached.

The first milestone succeeds when the user has personally exercised the MVP and approved its visual design and interaction model.

---

**End of Specification — Version 1.0**

