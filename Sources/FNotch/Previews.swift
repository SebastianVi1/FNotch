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
                       resuming: Bool = false,
                       mirror: Bool = false) -> some View {
    let model = PanelModel()
    model.isOpen = true
    model.notchSize = CGSize(width: 185, height: 32)
    model.panelSize = size
    model.mirrorOn = mirror
    model.openSize = size.openSize(mirror: mirror)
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
        .frame(width: model.openSize.width, height: model.openSize.height)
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

/// The column alone at its real size, so the text can be checked against its width.
@MainActor
private func mirrorColumn(_ display: MirrorDisplay, _ size: PanelSize) -> some View {
    MirrorColumn(display: display)
        .environment(\.panelScale, size.scale)
        .frame(width: size.mirrorWidth, height: size.size.height - 32)
        .background(.black)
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
#Preview("Mirror, Idle, Small") { openPanel(.solid, mirror: true) }
#Preview("Mirror, Idle, Medium") { openPanel(.solid, size: .medium, mirror: true) }
#Preview("Mirror, Idle, Translucent") { openPanel(.translucent, mirror: true) }
#Preview("Mirror, player, Small") { openPanel(.solid, longSong, size: .small, mirror: true) }
#Preview("Mirror, player, Medium") { openPanel(.solid, longSong, size: .medium, mirror: true) }
#Preview("Mirror, player, Translucent") { openPanel(.translucent, song, mirror: true) }
#Preview("Mirror column") {
    HStack(spacing: 0) {
        ForEach([MirrorDisplay.rest, .starting, .running, .denied, .unavailable], id: \.self) { display in
            MirrorColumn(display: display).frame(width: 130, height: 122)
        }
    }
    .background(.black)
}
#Preview("Mirror denied, Small") { mirrorColumn(.denied, .small) }
#Preview("Mirror denied, Medium") { mirrorColumn(.denied, .medium) }
#Preview("Mirror unavailable, Small") { mirrorColumn(.unavailable, .small) }
#Preview("Mirror unavailable, Medium") { mirrorColumn(.unavailable, .medium) }
#Preview("Settings") { SettingsView() }
#Preview("Beside the Notch") { besideNotch(.solid) }
#endif
