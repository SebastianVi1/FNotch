import AppKit
import FNotchCore
import SwiftUI

/// Chooses between the Idle view and the track being played.
struct PanelContentView: View {
    let model: PanelModel

    var body: some View {
        switch model.content {
        case .idle:
            IdleView(choice: model.idle, style: model.style)
        case .nowPlaying(let playing):
            NowPlayingView(nowPlaying: playing, artwork: model.artwork, style: model.style,
                           animatesProgress: model.animatesProgress, send: model.send)
        }
    }
}

/// Width kept free at the right edge for the gear button (icon, its padding and a margin).
let gearClearance: CGFloat = 52

/// Album art on the left, title and artist beside it.
struct NowPlayingView: View {
    let nowPlaying: NowPlaying
    let artwork: NSImage?
    let style: Style
    let animatesProgress: Bool
    let send: (PlaybackCommand) -> Void

    var body: some View {
        HStack(spacing: 20) {
            Artwork(image: artwork)
                .grayscale(style.showsColor ? 0 : 1)
            // Two title lines, artist, controls and bar come to about 120 pt, which fits the
            // 150 pt left under a 40 pt Notch with room to spare.
            VStack(alignment: .leading, spacing: 4) {
                Text(nowPlaying.title)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                Text(nowPlaying.artistText)
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(nowPlaying.artist == nil ? 0.45 : 0.75))
                    .lineLimit(1)
                Controls(isPlaying: nowPlaying.isPlaying, send: send)
                ProgressBar(nowPlaying: nowPlaying, animates: animatesProgress)
            }
            Spacer(minLength: 0)
        }
        .padding(.leading, 30)
        // Keeps the bar clear of the gear in the bottom right corner.
        .padding(.trailing, gearClearance)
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

private struct Controls: View {
    let isPlaying: Bool
    let send: (PlaybackCommand) -> Void

    var body: some View {
        HStack(spacing: 22) {
            button("backward.fill", "Previous", .previous)
            button(isPlaying ? "pause.fill" : "play.fill", isPlaying ? "Pause" : "Play", .togglePlayPause)
            button("forward.fill", "Next", .next)
        }
        .padding(.top, 2)
    }

    private func button(_ symbol: String, _ label: String, _ command: PlaybackCommand) -> some View {
        Button { send(command) } label: {
            Image(systemName: symbol).font(.system(size: 18)).foregroundStyle(.white)
                .frame(width: 28, height: 24).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// Time played, a bar, and the length. Redrawn twice a second, and only while `animates`;
/// otherwise drawn once and left alone. Hidden when the player gave no length.
private struct ProgressBar: View {
    let nowPlaying: NowPlaying
    let animates: Bool

    var body: some View {
        if nowPlaying.durationSeconds != nil {
            if animates {
                TimelineView(.periodic(from: .now, by: 0.5)) { context in bar(at: context.date) }
            } else {
                bar(at: .now)
            }
        }
    }

    private func bar(at date: Date) -> some View {
        let fraction = nowPlaying.progress(at: date) ?? 0
        let elapsed = nowPlaying.elapsedSeconds(at: date) ?? 0
        return HStack(spacing: 8) {
            Text(Self.clock(elapsed))
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.2))
                    Capsule().fill(.white).frame(width: geometry.size.width * fraction)
                }
            }
            .frame(height: 4)
            Text(Self.clock(nowPlaying.durationSeconds ?? 0))
        }
        .font(.system(size: 11).monospacedDigit())
        .foregroundStyle(.white.opacity(0.6))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Progress")
        .accessibilityValue("\(Int(fraction * 100)) percent")
    }

    private static func clock(_ seconds: Double) -> String {
        let whole = Int(seconds)
        return String(format: "%d:%02d", whole / 60, whole % 60)
    }
}
