# Resume the last song by opening YouTube Music

YouTube Music has no URL scheme or playback API that FNotch uses. To resume, FNotch opens the app in the background, waits until mediaremote-adapter reports a paused song, and sends play once. It waits because the adapter sends commands to whatever is playing, not to a chosen app, so play sent too early would reach another player. It can fail if YouTube Music reports nothing; FNotch then gives up after a timeout.

## Considered Options

- The API Server plugin for YouTube Music: a proper way to control it, but it needs setup by the user and a permission.
- Opening the website: the start of playback is unreliable.
