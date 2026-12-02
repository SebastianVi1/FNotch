# FNotch

A free, fluid Notch app for macOS. Early development.

Requires macOS 27 and Xcode 27. Older versions are not supported yet.

## Build and run

```sh
git clone https://github.com/SebastianVi1/FNotch.git
cd FNotch
scripts/make-app.sh
open build/FNotch.app
```

Hover over the Notch to open the Panel. Quit from the menu bar icon.

## Build in Xcode

Open `Package.swift` in Xcode, choose the `FNotch` scheme and press Run. Run the tests with `swift test` or Product > Test.

A run from Xcode is a bare executable, not an app bundle. The music player and launch at login do not work there: the now-playing adapter is bundled only by `scripts/make-app.sh`, and launch at login needs the app bundle. To try either, build with `scripts/make-app.sh` and open `build/FNotch.app`.

## Develop

- **See a change as you type:** open `Sources/FNotch/Previews.swift` in Xcode and show the canvas (Editor > Canvas).
- **Try it in the real app:** run `scripts/dev.sh`. It rebuilds and reopens FNotch each time you save. Press Control-C to stop.

## License

MIT, see [LICENSE](LICENSE).

The now-playing adapter in `Vendor/mediaremote-adapter` is third-party code under the BSD 3-Clause license, see [its LICENSE](Vendor/mediaremote-adapter/LICENSE). `scripts/make-app.sh` copies the license into the app.
