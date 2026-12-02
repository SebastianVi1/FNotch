# FNotch

A free, fluid Notch app for macOS. Early development.

Requires macOS 27 and Xcode 27 (or its command line tools). Older versions are not supported yet.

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

## License

MIT, see [LICENSE](LICENSE).
