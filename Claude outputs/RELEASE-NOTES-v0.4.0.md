## oMLX Inspector 0.4.0

The first public release. Build from source as described in the README. The app is not notarized, so there is no prebuilt download.

### Fixes

- Cancelling or failing a reindex (⌘R) no longer silently stops live monitoring.
- Changing the selection loads the detail once, removing a flicker and wasted work.
- Model output that ends in a quoted request line is shown as output, not as a request.
- One cleanup line that cancels several requests no longer produces duplicate timeline entries.
- Logs that start with blank lines no longer make the first record unreadable.

### Performance

- Live monitoring of large logs no longer copies the whole index on every update. A one-line append on a 208,000-record log dropped from about 100 ms to under 1 ms.
- Very long multi-line records index in linear time instead of quadratic time.
- Faster parsing, thanks to compiling log patterns and the timestamp formatter only once.

### Upgrading from an earlier private build

- The bundle identifier is now `io.github.yogivirabhadra.omlx-inspector`, so preferences start fresh.
- The first launch won't restore your last selection.

### Project

- MIT licensed.
- [EVIDENCE.md](EVIDENCE.md) documents every inference rule.
- [CONTRIBUTING.md](CONTRIBUTING.md) explains how to build and test your own copy.
