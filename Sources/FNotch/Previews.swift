#if DEBUG
import FNotchCore
import SwiftUI

// Xcode Previews with made-up data. Nothing here is in a release build.

@MainActor
private func openPanel(_ style: Style, _ content: PanelContent = .idle,
                       idle: IdleChoice = .clockAndWave,
                       size: CGSize = PanelGeometry.defaultOpenSize) -> some View {
    let model = PanelModel()
    model.isOpen = true
    model.notchSize = CGSize(width: 185, height: 32)
    model.panelSize = size
    model.style = style
    model.idle = idle
    model.content = content
    return PanelView(model: model)
        .frame(width: size.width, height: size.height)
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
#Preview("Player") { openPanel(.solid, song) }
#Preview("Player, long title, no artist") { openPanel(.solid, longSong) }
#Preview("Smallest Panel") {
    openPanel(.solid, longSong, size: CGSize(width: PanelGeometry.widthRange.lowerBound,
                                             height: PanelGeometry.heightRange.lowerBound))
}
#Preview("Largest Panel") {
    openPanel(.solid, song, size: CGSize(width: PanelGeometry.widthRange.upperBound,
                                         height: PanelGeometry.heightRange.upperBound))
}
#Preview("Beside the Notch") { besideNotch(.solid) }
#endif
