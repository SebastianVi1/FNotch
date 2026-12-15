<p align="center">
  <img src="logos/fnotch-icon.svg" width="160" alt="FNotch icon">
</p>

<h1 align="center">FNotch</h1>

<p align="center">Your Mac's notch takes up space. Might as well use it.</p>

FNotch is a free, open source app for macOS. Move your pointer to the notch and a small panel drops down. Move away and it's gone.

<!--
Demo GIF: save it as docs/demo.gif, then delete this line and the two comment marks around the block below.

<p align="center">
  <img src="docs/demo.gif" width="600" alt="The FNotch panel opening from the notch">
</p>
-->

## What you can do with it

- **Control your music.** See the cover, title and progress, and play, pause or skip. Click the cover to jump to the app that's playing.
- **See what's playing at a glance.** The cover and a little equalizer sit beside the notch while the panel is closed.
- **Pick up where you left off.** If you use the YouTube Music app, your last song waits there with a play button.
- **Check your face before a call.** Turn on the Mirror in Settings and click it to see your camera. Nothing is recorded, and the camera stops when the panel closes.
- **Send files to other devices.** Drop files in the AirDrop section, or in the LocalSend section to send them to a computer or phone near you that runs [LocalSend](https://localsend.org). It shows each device by name, and you pick where the files go. FNotch sends only; it does not receive.
- **Check the time.** When nothing is playing you get a clock, a soft wave, or both.

## Make it yours

Open Settings from the gear in the panel or from the menu bar icon.

- Three styles: solid, translucent, or black and white
- Two panel sizes: small and medium
- Turn the music player or the Mirror on and off
- Launch at login

## Install

There's no download yet, so you build it yourself. You need macOS 27 and Xcode 27.

```sh
git clone https://github.com/SebastianVi1/FNotch.git
cd FNotch
scripts/make-app.sh
open build/FNotch.app
```

Then hover over the notch. To quit, use the menu bar icon.

FNotch is still young, so expect some rough edges. If you find one, [open an issue](https://github.com/SebastianVi1/FNotch/issues). Ideas are welcome too.

## For developers

Open `Package.swift` in Xcode, choose the `FNotch` scheme and press Run. Run the tests with `swift test` or Product > Test.

A run from Xcode is a bare executable, not an app bundle, so the music player and launch at login don't work there. To try them, build with `scripts/make-app.sh` and open `build/FNotch.app`.

- To see changes as you type, open `Sources/FNotch/Previews.swift` and show the canvas (Editor > Canvas).
- To try them in the real app, run `scripts/dev.sh`. It rebuilds and reopens FNotch each time you save. Press Control-C to stop.

## License

MIT, see [LICENSE](LICENSE).

The now-playing adapter in `Vendor/mediaremote-adapter` is third-party code under the BSD 3-Clause license, see [its LICENSE](Vendor/mediaremote-adapter/LICENSE). `scripts/make-app.sh` copies the license into the app.
