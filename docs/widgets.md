# Widgets

A **Widget** is an optional column of the open **Panel**. It sits to the right of the player
(or the **Idle view**), is off by default, and is added or removed in **Settings**, in the
"Widgets" section. Today there is one: the **Mirror**.

## How the Panel lays out Widgets

- The player/Idle view never shrinks. It always has exactly `PanelSize.size.width`.
- Each added Widget adds its own width on the right, multiplied by the Panel's scale
  (`PanelSize.scale`). The Mirror's is `PanelSize.mirrorWidth`, 130 x scale.
- The height is fixed by the Panel size. A Widget fits that height; it never makes the Panel taller.
- The Panel stays centered on the **Notch**. The settings gear and the clock move with the
  new edges because the top strip is laid out from the full open width.
- All sizes in a Widget are multiplied by `panelScale` (the environment value), so text is
  drawn larger at Medium instead of being stretched.
- One size rules everything: `PanelModel.openSize`, which comes from
  `PanelSize.openSize(mirror:)`. The window frame, the hover area and the Panel's shape all
  use it. Do not compute a width anywhere else.
- Removed means gone: with the Widget off, its views are not in the view tree and
  `openSize` is the plain Panel size, so the Panel is exactly as it was.
- Columns have a fixed order, left to right: player/Idle view, then the Widgets in the
  order they are added to the code. A thin divider sits before each column and counts as
  part of that column's width.
- Maximum: the total width must fit the screen. Nothing enforces this today. With one
  Widget (Medium is 480 + 156 = 636 pt) it cannot go wrong. It must be handled before many
  Widgets exist, for example by limiting the choices in Settings or by refusing a Widget
  that does not fit the smallest screen.

## Rules for what a Widget does

- No work, no permission prompts and no battery use until the user clicks it, and none
  while the Panel is closed. Adding the Widget in Settings must not start anything.
- Anything a click starts stops in every one of these cases: a second click on the Widget,
  the Panel closing, the Widget being switched off in Settings, the display sleeping, the
  screen locking, a user switch, and (for the Mirror) the built-in screen going away.
  Reopening the Panel never starts it again by itself.
- Permission is asked on the first click, not at launch. If the Panel closes before the
  answer arrives, the work does not start.
- Every state has a way back to rest: a click anywhere on a message tile turns the Widget off (a button on the tile, such as
  "Camera settings", does its own job and does not).
- Views take plain state (not the service), so previews need no hardware.

## Worked example: the Mirror

| Part | File |
| --- | --- |
| Setting `mirror`, off by default | `Sources/FNotchCore/Settings.swift` |
| Width and `openSize(mirror:)` | `Sources/FNotchCore/PanelSize.swift` |
| Added (`mirrorOn`) and wanted (`showsMirror`) state; closing clears it | `Sources/FNotchCore/PanelBehavior.swift` |
| Observable setting that holds the Panel open 2 s when changed | `Sources/FNotch/AppSettings.swift` |
| The camera: starts and stops on request, asks permission | `Sources/FNotch/Camera.swift` |
| Follows the setting, resizes the window, starts and stops the camera | `Sources/FNotch/PanelController.swift` |
| Column view: rest, starting, live, denied, unavailable | `Sources/FNotch/MirrorView.swift` |
| Divider, column and width in the Panel | `Sources/FNotch/PanelView.swift` |
| The switch | `Sources/FNotch/SettingsWindow.swift` |
| Camera usage text | `Support/Info.plist` |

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
3. Width: add `calendarWidth` (a number x scale) to `Sources/FNotchCore/PanelSize.swift` and
   include it in `openSize`.
4. State: if a click starts something, add "added" and "wanted" flags to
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
8. Panel: add the divider and column to `PanelView.content`, after the existing columns.
9. Settings: a `Toggle` in the "Widgets" section of `Sources/FNotch/SettingsWindow.swift`.
10. `Support/Info.plist`: add a usage description if the Widget needs a permission.
11. `GLOSSARY.md`: add the Widget's name.
12. Previews: `Sources/FNotch/Previews.swift`, at rest and in each message state, at Small
    and Medium, in Translucent.
13. Tests in `Tests/FNotchCoreTests/`: setting default and round trip, `openSize` with and
    without it, and the behavior rules from step 4.

## No Widget framework, on purpose

There is no general Widget system today. With one Widget it would be guesswork. When the
second Widget arrives, replace the `mirror: Bool` of `openSize` with a set of added
Widgets, and let `PanelView` loop over them in their fixed order. This is future work; none
of it exists yet.
