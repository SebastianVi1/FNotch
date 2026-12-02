# Read now-playing information through mediaremote-adapter

Since macOS 15.4, ordinary apps cannot read what is currently playing. FNotch will use the [mediaremote-adapter](https://github.com/ungive/mediaremote-adapter) workaround so the player works with any source, including YouTube Music in a browser. We accept that a macOS update could break it.

## Considered Options

- Integrate only with YoutubeMusic and Apple Music: less likely to break, but ignores browser playback.
