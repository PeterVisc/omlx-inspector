# Workspace transitions and decisions

2026-11-27. UI state is main-actor isolated. Search/detail workers check cancellation before publishing results. All preference reads/writes use an injected `UserDefaults` instance; production defaults to the existing standard domain, tests use disposable suites.

| Transition | Search | Selection/detail | Follow and boundary |
| --- | --- | --- | --- |
| Browse mode | Cancel both searches, clear provenance/errors and dismiss sheet | Preserve each pane's selection; load the active pane | Stop following; preserve boundary |
| Load | Cancel both searches and detail immediately | Keep old snapshot until successful load; replace selection on success | Stop old monitor; reset boundary on success |
| Adopt generation | Cancel searches; clear old selection/detail and structured state | Select evidence in the new generation | Remove old boundary |
| Clear Display | Cancel/clear/dismiss | Clear both selections and detail | New boundary; reset filters; monitor and follow |
| Show History | Cancel/clear/dismiss both modes | Preserve valid selection or select first record / last turn | Remove boundary and stop following |
| Record filters | Cancel/clear/dismiss | Preserve selection only if still included | Stop following |
| Follow latest | Filter changes invalidate record search | Select latest visible evidence | Reset relevant filters and new-event count; adopt pending generation |

Decisions: use a distinct two-case record inspector enum so Readable cannot enter that pane; dynamic logger filters use `.named(String)`. Invalid saved preferences fall back to the earlier defaults. Clear both search modes on Show History and generation adoption: retaining results from an earlier scope is misleading. Reset search generation/size alongside results. A single broad reset is avoided because Clear Display and Show History intentionally preserve different state.

App tests exercise these transitions and preference compatibility. Native view rendering and the manual smoke procedure supplement state tests; they do not establish comprehensive accessibility coverage.
