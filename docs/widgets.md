# Widgets

A **Widget** is an optional column of the open **Panel**. It sits to the right of the player
(or the **Idle view**), is off by default, and is added or removed in **Settings**, in the
"Widgets" section. Today there are four: the **Mirror**, the **Calendar**, the **Pomodoro** and the **Clipboard notes**.

## How the Panel lays out Widgets

- The player/Idle view never shrinks. It always has exactly `PanelSize.size.width`.
- Each added Widget adds its own width on the right, multiplied by the Panel's scale
  (`PanelSize.scale`). The Mirror's is `PanelSize.mirrorWidth`, 130 x scale; the Calendar's
  is `PanelSize.calendarWidth`, 170 x scale; the Pomodoro's is `PanelSize.pomodoroWidth`,
  120 x scale; the Clipboard notes' is `PanelSize.clipboardWidth`, 150 x scale.
- The height is fixed by the Panel size. A Widget fits that height; it never makes the Panel taller.
- The Panel stays centered on the **Notch**. The settings gear and the clock move with the
  new edges because the top strip is laid out from the full open width.
- All sizes in a Widget are multiplied by `panelScale` (the environment value), so text is
  drawn larger at Medium instead of being stretched.
- One size rules everything: `PanelModel.openSize`, which comes from
  `PanelSize.openSize(widgets:)`, taking the `Set<Widget>` of added Widgets. The window frame, the hover area and the Panel's shape all
  use it. Do not compute a width anywhere else.
- Removed means gone: with the Widget off, its views are not in the view tree and
  `openSize` is the plain Panel size, so the Panel is exactly as it was.
- The player/Idle view is always first, on the left. The added Widgets follow in the order
  the user set in Settings (`Settings.widgetOrder`, a `[Widget]` that always names every Widget
  once; the default is the enum's case order). Settings shows them as a bar in that order and moves a
  Widget with its left and right arrows; a move changes only the columns, never the Panel's size. A thin divider sits before
  each column and counts as part of that column's width.
- Maximum: the total width must fit the screen. Nothing enforces this today. With one
  Widget (Medium is 480 + 156 = 636 pt, or 480 + 204 = 684 pt with the Calendar) it cannot
  go wrong; with Mirror and Calendar, Medium is 480 + 156 + 204 = 840 pt; with all three Widgets it is
  480 + 156 + 204 + 144 + 180 = 1164 pt. It must be handled before many
  Widgets exist, for example by limiting the choices in Settings or by refusing a Widget
  that does not fit the smallest screen.

## Rules for what a Widget does

- No work, no permission prompts and no battery use until the user clicks it, and none
  while the Panel is closed. Adding the Widget in Settings must not start anything.
- Anything a click starts (except the Pomodoro, see below) stops in every one of these cases: a second click on the Widget,
  the Panel closing, the Widget being switched off in Settings, the display sleeping, the
  screen locking, a user switch, and (for the Mirror) the built-in screen going away.
  Reopening the Panel never starts it again by itself. The one exception is the Calendar:
  once the user has already allowed calendar access, today's events load by themselves each
  time the Panel opens with the Calendar added. That is a cheap read; nothing keeps running
  after it except a notification observer, which ends with the Panel. The Calendar never
  asks for permission on opening, only on a click. A click on the loaded list (even an
  empty one) goes back to rest and removes that observer; the next Panel open loads it again.
- The other exception is the Pomodoro, which is a clock the user started on purpose. Once
  started, it keeps running while the Panel is closed and through display sleep, screen lock
  and user switch; none of those stop it. Only the user (a click to pause, or the reset
  action) or removing the Widget in Settings stops it, and removing it also resets it. It
  stores the end time (a wall-clock `Date`), not a counter, so the time stays right across
  sleep; a phase that ended during sleep finishes on the next tick after wake. When a phase
  ends it plays a system sound, opens the Panel briefly (the same 2 s hold as a Settings
  change) and switches to the other phase, ready: it never starts the next phase itself. It
  ticks once a second only while running; with nothing running there is no work at all. Adding
  the Widget starts nothing.
- The Clipboard notes read the clipboard only when the user presses Paste, and copy only when
  the user clicks a note. Nothing is watched, so the widget does no work while shown. Its
  notes are saved (in `UserDefaults`, at most 20 of up to 2,000 characters each) and are kept
  when the widget is removed; only the cross on a note deletes it.
- Permission is asked on the first click, not at launch. If the Panel closes before the
  answer arrives, the work does not start.
- Every state has a way back to rest: a click anywhere on a message tile turns the Widget off (a button on the tile, such as
  "Camera settings", does its own job and does not).
- Views take plain state (not the service), so previews need no hardware.

## Worked example: the Mirror

| Part | File |
| --- | --- |
| Setting `mirror`, off by default | `Sources/FNotchCore/Settings.swift` |
| Width and `openSize(widgets:)` | `Sources/FNotchCore/PanelSize.swift` |
| Added (`mirrorOn`) and wanted (`showsMirror`) state; closing clears it | `Sources/FNotchCore/PanelBehavior.swift` |
| Observable setting that holds the Panel open 2 s when changed | `Sources/FNotch/AppSettings.swift` |
| The camera: starts and stops on request, asks permission | `Sources/FNotch/Camera.swift` |
| Follows the setting, resizes the window, starts and stops the camera | `Sources/FNotch/PanelController.swift` |
| Column view: rest, starting, live, denied, unavailable | `Sources/FNotch/MirrorView.swift` |
| Divider, column and width in the Panel | `Sources/FNotch/PanelView.swift` |
| The switch | `Sources/FNotch/SettingsWindow.swift` |
| Camera usage text | `Support/Info.plist` |

The Pomodoro has no permission and no Panel-open state: `Settings.pomodoro`,
`PanelSize.pomodoroWidth`, `PanelBehavior.pomodoroOn` (added; no `runs` flag), `Pomodoro.swift`
(`PomodoroPhase`, `PomodoroRun`, `PomodoroTimer`, `PomodoroDisplay`, all pure) and
`PomodoroService.swift`. The controller does not put it in `stopWidgets()`.

The Clipboard notes follow the same pattern without a state flag: `Settings.clipboardNotes`,
`PanelSize.clipboardWidth`, `PanelBehavior.clipboardNotesOn`, `ClipboardNotes.swift` (the pure
list: newest first, trimmed, no repeats, capped), `ClipboardNotesService.swift` (the pasteboard
and saving, reading only on a click) and `ClipboardNotesView.swift`. Nothing is stopped on close
because nothing runs.

The Calendar follows the same pattern: `Settings.calendar`, `PanelSize.calendarWidth`,
`PanelBehavior.calendarOn` and `runsCalendar` (open and added), `CalendarService.swift`
(EventKit, read-only, rest / loading / today / denied), `CalendarItems.swift` (`CalendarItem`,
`CalendarDisplay`, and the pure logic for today's list), and
`NSCalendarsFullAccessUsageDescription` in `Support/Info.plist`. The controller loads and
stops the service in one place (`syncModel`), from `runsCalendar`.

`PanelView.content` draws the player/Idle view at exactly `panelSize.size.width`, then a
one-point divider and `MirrorView`, which together take exactly `mirrorWidth`. In the
Translucent Style the Idle view's glow is drawn once across the whole Panel while the
Mirror is added, so it does not end at the divider.

`MirrorColumn` takes a plain `MirrorDisplay` (rest, starting, running, denied, unavailable).
`MirrorView` turns the model's `showsMirror` and `camera.state` into that value. The live
image exists only in the running state.

## Adding a Widget (for example, Calendar)

1. Setting and saving: add `calendar: Bool = false` to `Settings` with its key, in
   `Sources/FNotchCore/Settings.swift`.
2. `AppSettings`: add the property in `Sources/FNotch/AppSettings.swift`. Its setter calls
   `holdPanelOpen()` so the user sees the new column.
3. Width: add `calendarWidth` (a number x scale) to `Sources/FNotchCore/PanelSize.swift`. It
   is counted by `openSize(widgets:)` once the Widget is in the `Widget` enum (step 4).
4. State: add the Widget to the `Widget` enum (`Sources/FNotchCore/Widget.swift`), its width
   to `PanelSize.width(of:)`, and, if a click starts something, "added" and "wanted" flags to
   `Sources/FNotchCore/PanelBehavior.swift`, cleared by every close and by removing the
   Widget. Otherwise skip this step.
5. Service: a `@MainActor @Observable` class in `Sources/FNotch/` that does nothing until
   asked, like `Camera`. Put the work here, not in the view.
6. Controller: in `Sources/FNotch/PanelController.swift` follow the setting (as
   `observeMirror()` does), give `PanelModel` the new fields, compute the window and
   geometry from `openSize`, and start and stop the service. Stop it on every case above, including sleep, lock and user switch.
7. Column view: a new file in `Sources/FNotch/`, taking plain state. Scale sizes with
   `panelScale`, clear the Panel's bottom corner (44 x scale), and give every state a way
   back to rest and an accessibility label.
8. Panel: add the column to `PanelView.widgetColumn`; `PanelView.content` draws it in the user's order.
9. Settings: a `Toggle` in the "Widgets" section of `Sources/FNotch/SettingsWindow.swift`.
10. `Support/Info.plist`: add a usage description if the Widget needs a permission.
11. `GLOSSARY.md`: add the Widget's name.
12. Name and order: a `title` in `Widget.swift` (shown in Settings). A new case is added at
    the end of the enum, which is its default place in the order; `Widget.complete` adds it to
    saved orders that predate it. `PanelModel.isAdded` and `PanelView.widgetColumn` need a case.
13. Previews: `Sources/FNotch/Previews.swift`, at rest and in each message state, at Small
    and Medium, in Translucent.
14. Tests in `Tests/FNotchCoreTests/`: setting default and round trip, `openSize` with and
    without it, and the behavior rules from step 4.

## No Widget framework, on purpose

There is no general Widget system. The `Widget` enum and a `Set<Widget>` are all there is:
`PanelSize.openSize(widgets:)` adds the width of each added Widget, and `PanelView` draws the
columns in the enum's case order. Each Widget has its own service and state; nothing is
shared between them beyond that.
