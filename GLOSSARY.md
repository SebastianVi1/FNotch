# FNotch

A free Mac app that turns the area around the screen's camera cutout into a small interactive surface.

## Language

**Notch**:
The physical camera cutout at the top of the built-in screen.
_Avoid_: Island

**Panel**:
The surface the app shows around the **Notch**, which opens when the pointer hovers over it.
_Avoid_: Window, popup, drawer

**Style**:
The look of the **Panel**: Solid (opaque black), Translucent (dark and see-through) or Black and white (opaque black, with no color in what it shows).
_Avoid_: Theme, skin, mode

**Idle view**:
What the open **Panel** shows when nothing is playing.
_Avoid_: Empty state, home screen

**Last song**:
The most recent song played in the YouTube Music app, which the **Idle view** offers to resume.

**Settings**:
The place where the user chooses how the app behaves and looks, including the **Style**.
_Avoid_: Config panel, preferences, options (the word **Panel** means only the surface around the **Notch**)

**Widget**:
An optional column of the open **Panel** that the user adds or removes in **Settings**.

**Mirror**:
The **Widget** that shows the live camera, only while the user asks for it.

**Calendar**:
The **Widget** that lists today's events from the user's calendars.

**Pomodoro**:
The **Widget** with a focus timer that alternates 25 minutes of focus and 5 minutes of break.

**Clipboard notes**:
The **Widget** that keeps the text the user saves from the clipboard, and copies a saved note back when clicked.
_Avoid_: Clipboard history, snippets

**Navbar**:
The row of buttons left of the **Notch** in the open **Panel**: one for each **Section**, then the gear that opens **Settings**.

**Section**:
A page of the open **Panel** chosen from the **Navbar**: **Home** (the player or **Idle view** with the **Widgets**), **AirDrop** (a drop area that sends files) or **LocalSend** (the same, to a device chosen by name). The Panel reopens on the last Section shown.

**Recipient**:
The device near the user, running LocalSend, that the **LocalSend** section sends files to. It is shown by the name its owner gave it.
_Avoid_: Peer, target
