# Select the playing tab in Safari through Apple events

When the song plays in Safari, a click on the cover brings Safari forward and then selects the YouTube tab playing it. FNotch runs a constant script with `osascript`; the song title is passed as an argument, never put into the script source. macOS asks the user once to allow FNotch to control Safari (`NSAppleEventsUsageDescription`). The tab is found by its title, which can differ from the song's, so it may fail; then Safari simply stays in front.

Firefox only comes forward. Reaching its tabs would need the Accessibility permission, which lets FNotch control any app, a wider grant than this feature is worth.

## Considered Options

- Accessibility for every browser: one mechanism, but the permission is too broad.
- Safari only through Apple events: a narrow permission, limited to one app.
