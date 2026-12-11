---
name: mac-development
description: Architecture, folder structure and clean-code practices for native macOS apps in Swift, SwiftUI and AppKit built with Swift Package Manager. Use whenever writing, changing, refactoring, reviewing or planning Mac app code (a new feature, view, window, menu bar item, setting, system API integration, test or package target), even if the request only says "add X to the app" and never mentions architecture or code quality.
---

# Mac development

Aim for the least code that does the job and that a reader understands on the first pass. Every type, file and protocol is something the next person has to load into their head, so each one has to earn its place.

The project's own instructions, glossary, decision records and existing conventions come first. Use this skill to fill the gaps, and don't restructure working code to match it unless asked.

Targets: the latest Swift and macOS, SwiftUI first, AppKit where SwiftUI can't do it. No fallbacks or `#available` branches for older systems.

## Before writing code

1. Read the code you are about to change and its nearest neighbours. Reuse what exists.
2. Check `Package.swift` for the Swift version, platform and targets.
3. If an API may be newer than what you know, check the SDK or Apple's documentation. A plausible but invented modifier costs more than a lookup.

## Architecture: decisions apart from effects

Split the app into two targets:

- **`<App>Core`** (library): what the app *decides*. State, rules, parsing, formatting. Value types that can be tested without a screen, a clock or the system.
- **`<App>`** (executable): what the app *does*. Views, windows, system APIs, processes, files, timers.

The shell tells Core what happened; Core updates its state and says what should happen; the shell does it.

```swift
// Core: no timers, no system calls. Time is an argument, so tests don't sleep.
public struct DownloadFlow: Sendable {
    public private(set) var isRunning = false
    private var deadline = 0.0

    public init() {}

    /// False when a download is already running.
    public mutating func begin(at now: Double) -> Bool {
        guard !isRunning else { return false }
        isRunning = true
        deadline = now + 20
        return true
    }

    public mutating func time(passesTo now: Double) {
        if now >= deadline { isRunning = false }
    }
}
```

The shell owns the real clock and the real download. This is why the rules stay testable.

- Core may import Foundation, CoreGraphics and Observation. It does not import SwiftUI, AppKit or system service frameworks.
- Put a protocol in front of a system service only when Core logic depends on its answers (login items, permissions), so tests can fake it. One conformer and no test that needs a fake means no protocol.
- State has one owner. If the system is the source of truth (permissions, login item, display layout), re-read it instead of saving a copy that drifts.
- Derive values with computed properties rather than storing flags that must be kept in step.
- Skip layers that only forward calls: view models that mirror a model, managers, repositories, coordinators, dependency containers. SwiftUI views can read an `@Observable` model directly.

A very small app or script-like tool can be one target. Split when there are rules worth testing.

## Folder structure

```
Package.swift
Sources/
  <App>Core/          rules and state
  <App>/              app entry point, views, windows, system adapters
Tests/
  <App>CoreTests/     mirrors Core, one test file per subject
Support/              Info.plist, entitlements, icons
scripts/              build the .app bundle, run during development
docs/adr/             decisions that are hard to reverse
```

- One main type per file, named after it. Small helper types and extensions stay beside their only user.
- Keep a target flat until it is hard to scan (roughly 15 to 20 files), then group by feature (`Player/`, `Settings/`), not by kind (`Views/`, `Models/`, `Services/`). A change usually touches one feature.
- No `Utils.swift`, `Helpers.swift` or `Constants.swift`. Put things on the type they belong to.
- Vendored third-party code goes in `Vendor/` with its license.

## Clean code

- Name things with the project's domain words, and use the same word everywhere.
- Prefer `struct` and `enum`. Use a `final class` for identity, shared observable state or AppKit subclassing.
- Make invalid states unrepresentable: an enum with associated values beats several optionals and booleans.
- Default to `private`. In Core, mark `public` only what the app uses; use `public private(set)` for state that changes through methods.
- Exit early with `guard`. Keep functions at one level of detail.
- No force unwraps or `try!` on anything that comes from outside the code. Ignore an error with `try?` only when there is truly nothing to do; otherwise show it or log it with `Logger` from `OSLog`, not `print`.
- Name a magic number as a `static let` on the owning type.
- Comment the reason, the constraint or the surprise ("the system drops events while...") and not what the line says. Use `///` on declarations.
- Don't add options, generics or extension points for needs nobody has yet. Delete dead code.
- Add a dependency only when writing it yourself would be clearly worse, and say so to the user first.

## Concurrency

- Use Swift concurrency with the strict checking of Swift 6. UI types and observable models are `@MainActor`; Core value types are `Sendable`.
- Use `async`/`await` and `Task` in place of GCD. Keep the handle of a task you may need to cancel, and check `Task.isCancelled` after sleeping.
- Move work off the main actor only when it is slow (disk, decoding, child processes).
- Fix isolation errors properly. `@unchecked Sendable` and `nonisolated(unsafe)` need a comment proving why they are safe.
- Sleep until the next known change or react to a notification instead of polling.

## SwiftUI and AppKit

- State: `@State` for what a view owns, plain properties for what it is given, `@Bindable` for bindings into an `@Observable` model. Not `ObservableObject` / `@Published`.
- Keep `body` short. Extract a subview `struct` when a part has a name or its own state.
- Views show state and send actions; decisions go in Core.
- Follow the platform: system controls, semantic colors and fonts, SF Symbols, standard shortcuts (⌘, for Settings, ⌘Q to quit). Label icon-only controls for accessibility and respect Reduce Motion.
- Use `MenuBarExtra`, `Window` and the `Settings` scene before building windows by hand.
- Reach for AppKit (`NSPanel`, `NSWindow`, `NSViewRepresentable`, global event monitors) when SwiftUI lacks the control over windows or events. Keep it in a small adapter type, and remove observers and monitors you add.
- Add `#Preview` for each visually distinct state.

## System integration

- Wrap each system API in one small type that translates it into your own types, so the rest of the app never sees the framework.
- Check permissions where they are used and handle refusal with a useful state in the UI.
- A bare Swift package executable has no app bundle. Features that need a bundle identifier, `Info.plist` or signing (login items, notifications, many permissions) must be tried from the built `.app`.
- Private APIs and workarounds can break with any macOS update. Isolate them, make failure harmless, and record the decision in `docs/adr/`.

## Tests

- Use Swift Testing (`@Test`, `#expect`) on Core. Test behaviour through the public interface, not private details.
- Name a test as a sentence about behaviour: `panelClosesAfterThePointerLeaves`.
- Pass in time, `UserDefaults` suites and services, so tests never sleep or touch the user's real data.
- For a bug, write the failing test first. For a new rule, cover the normal case and the edges.
- Don't write tests that only restate the code or check that SwiftUI draws.

## Finish

1. `swift build` with no new warnings.
2. `swift test` passes.
3. For anything visible or system-related, run the real app. If you can't see or exercise it, say what is left for the user to check.
4. Reread the diff and remove what the task didn't need.
5. Report what changed and what was not verified.
