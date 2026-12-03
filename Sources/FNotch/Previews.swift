#if DEBUG
import AppKit
import FNotchCore
import SwiftUI

// Xcode Previews with made-up data. Nothing here is in a release build.

@MainActor
private func openPanel(_ style: Style, _ content: PanelContent = .idle,
                       idle: IdleChoice = .clockAndWave,
                       size: PanelSize = .small,
                       resumable: LastSong? = nil, resumableArtwork: NSImage? = nil,
                       resuming: Bool = false) -> some View {
    let model = PanelModel()
    model.isOpen = true
    model.notchSize = CGSize(width: 185, height: 32)
    model.panelSize = size
    model.style = style
    model.idle = idle
    model.content = content
    // The same rule the app uses, so a clock-only Idle view offers no song.
    var behavior = PanelBehavior(idle: idle)
    behavior.lastSong = resumable
    model.resumableSong = behavior.resumableSong
    model.resumableArtwork = resumableArtwork
    model.isResuming = resuming
    return PanelView(model: model)
        .frame(width: size.size.width, height: size.size.height)
        // Something behind the Panel, so Translucent can be told apart.
        .padding(40)
        .background(LinearGradient(colors: [.orange, .blue], startPoint: .leading, endPoint: .trailing))
}

@MainActor
private func besideNotch(_ style: Style) -> some View {
    let model = PanelModel()
    model.notchSize = CGSize(width: 185, height: 32)
    model.style = style
    model.showsBesideNotch = true
    model.isPlaying = true
    return PanelView(model: model).frame(width: 440, height: 80).background(.gray)
}

private let song = PanelContent.nowPlaying(NowPlaying(title: "Made Up Song", artist: "Made Up Band"))
private let longSong = PanelContent.nowPlaying(
    NowPlaying(title: "A Very Long Made Up Song Title That Needs Two Whole Lines", artist: nil))

#Preview("Idle, Solid") { openPanel(.solid) }
#Preview("Idle, Translucent") { openPanel(.translucent) }
#Preview("Idle, Black and white") { openPanel(.blackAndWhite) }
#Preview("Idle, clock only") { openPanel(.solid, idle: .clockOnly) }
#Preview("Idle, wave only") { openPanel(.solid, idle: .waveOnly) }
private let lastSong = LastSong(title: "Made Up Song", artist: "Made Up Band")
private let longLastSong = LastSong(title: "A Very Long Made Up Song Title That Needs To Truncate",
                                    artist: "Made Up Band Featuring Another Made Up Band")
/// A small generated cover, so the preview shows art without a file.
private let madeUpCover = NSImage(size: NSSize(width: 144, height: 144), flipped: false) { rect in
    NSGradient(colors: [.systemPink, .systemIndigo])?.draw(in: rect, angle: 45)
    return true
}

#Preview("Idle, last song") { openPanel(.solid, resumable: lastSong) }
#Preview("Idle, last song, with artwork") {
    openPanel(.solid, resumable: lastSong, resumableArtwork: madeUpCover)
}
#Preview("Idle, last song, clock only") { openPanel(.solid, idle: .clockOnly, resumable: lastSong) }
#Preview("Idle, last song, long title") { openPanel(.solid, resumable: longLastSong) }
#Preview("Idle, last song, 12-hour clock") {
    openPanel(.solid, resumable: lastSong).environment(\.locale, Locale(identifier: "en_US"))
}
#Preview("Idle, last song, resuming") { openPanel(.solid, resumable: lastSong, resuming: true) }
#Preview("Idle, last song, long title, smallest Panel") {
    openPanel(.solid, size: .small, resumable: longLastSong)
}
#Preview("Idle, wave only, last song") { openPanel(.blackAndWhite, idle: .waveOnly, resumable: lastSong) }
#Preview("Player") { openPanel(.solid, song) }
#Preview("Player, paused") {
    openPanel(.solid, .nowPlaying(NowPlaying(title: "Made Up Song", artist: "Made Up Band", isPlaying: false)))
}
#Preview("Player, with clock, 12-hour") {
    openPanel(.solid, song).environment(\.locale, Locale(identifier: "en_US"))
}
#Preview("Player, long title, no artist") { openPanel(.solid, longSong) }
#Preview("Player, Small") { openPanel(.solid, longSong, size: .small) }
#Preview("Player, Medium") { openPanel(.solid, longSong, size: .medium) }
#Preview("Settings") { SettingsView() }
#Preview("Beside the Notch") { besideNotch(.solid) }
#endif
