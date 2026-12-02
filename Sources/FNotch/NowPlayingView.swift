import AppKit
import FNotchCore
import SwiftUI

/// Chooses between the Idle view and the track being played.
struct PanelContentView: View {
    let model: PanelModel

    var body: some View {
        switch model.content {
        case .idle:
            IdleView(showsClock: model.showsClock, showsWave: model.showsWave)
        case .nowPlaying(let playing):
            NowPlayingView(nowPlaying: playing, artwork: model.artwork)
        }
    }
}

/// Album art on the left, title and artist beside it.
struct NowPlayingView: View {
    let nowPlaying: NowPlaying
    let artwork: NSImage?

    var body: some View {
        HStack(spacing: 20) {
            Artwork(image: artwork)
            VStack(alignment: .leading, spacing: 4) {
                Text(nowPlaying.title)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                Text(nowPlaying.artistText)
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(nowPlaying.artist == nil ? 0.45 : 0.75))
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}

private struct Artwork: View {
    let image: NSImage?
    private let side: CGFloat = 96

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image).resizable().scaledToFill()
            } else {
                ZStack {
                    Color.white.opacity(0.1)
                    Image(systemName: "music.note")
                        .font(.system(size: 34))
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityHidden(true)
    }
}
