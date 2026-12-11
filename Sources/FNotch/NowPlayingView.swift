import AppKit
import FNotchCore
import SwiftUI

/// Chooses between the Idle view and the track being played.
struct PanelContentView: View {
    let model: PanelModel
    var drawsGlow = true

    var body: some View {
        switch model.content {
        case .idle:
            IdleView(choice: model.idle, style: model.style, song: model.resumableSong,
                     artwork: model.resumableArtwork, isResuming: model.isResuming, drawsGlow: drawsGlow,
                     resume: model.resume)
        case .nowPlaying(let playing):
            NowPlayingView(nowPlaying: playing, artwork: model.artwork, style: model.style,
                           animatesProgress: model.animatesProgress, send: model.send,
                           openSource: model.openSource)
        }
    }
}

private struct PanelScaleKey: EnvironmentKey { static let defaultValue: CGFloat = 1 }

extension EnvironmentValues {
    /// How much bigger than the smallest preset the open Panel is. Views multiply their
    /// sizes by it, so text is drawn at the larger size rather than stretched.
    var panelScale: CGFloat {
        get { self[PanelScaleKey.self] }
        set { self[PanelScaleKey.self] = newValue }
    }
}

/// Album art on the left, title and artist beside it.
struct NowPlayingView: View {
    let nowPlaying: NowPlaying
    let artwork: NSImage?
    let style: Style
    let animatesProgress: Bool
    let send: (PlaybackCommand) -> Void
    let openSource: () -> Void
    @Environment(\.panelScale) private var s
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Two colors from the art, for the backdrop and the progress bar; nil until read.
    @State private var palette: [Color]?

    /// The colors in use: none in Black and white, so the player stays gray.
    private var tint: [Color]? { style.showsColor ? palette : nil }

    var body: some View {
        HStack(spacing: 16 * s) {
            Button(action: openSource) {
                Artwork(image: artwork, side: 96 * s)
                    .grayscale(style.showsColor ? 0 : 1)
                    .id(artwork.map(ObjectIdentifier.init))
                    .transition(.opacity)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open the app playing this song")
            VStack(alignment: .leading, spacing: 2 * s) {
                Text(nowPlaying.title)
                    .font(.system(size: 15 * s, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .contentTransition(.opacity)
                Text(nowPlaying.artistText)
                    .font(.system(size: 11 * s))
                    .foregroundStyle(.white.opacity(nowPlaying.artist == nil ? 0.45 : 0.75))
                    .lineLimit(1)
                    .contentTransition(.opacity)
                Controls(isPlaying: nowPlaying.isPlaying, send: send)
                ProgressBar(nowPlaying: nowPlaying, animates: animatesProgress, tint: tint)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 26 * s)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            if let tint {
                AmbientBackdrop(colors: tint, animates: !reduceMotion)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.4), value: nowPlaying.title)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.4), value: artwork.map(ObjectIdentifier.init))
        .task(id: artwork.map(ObjectIdentifier.init)) {
            palette = artwork.flatMap(ArtPalette.colors(for:))
        }
        .accessibilityElement(children: .contain)
    }
}

private struct Controls: View {
    let isPlaying: Bool
    let send: (PlaybackCommand) -> Void
    @Environment(\.panelScale) private var s
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 20 * s) {
            button("backward.fill", "Previous", .previous)
            button(isPlaying ? "pause.fill" : "play.fill", isPlaying ? "Pause" : "Play", isPlaying ? .pause : .play)
            button("forward.fill", "Next", .next)
        }
    }

    private func button(_ symbol: String, _ label: String, _ command: PlaybackCommand) -> some View {
        Button { send(command) } label: {
            Image(systemName: symbol).font(.system(size: 15 * s)).foregroundStyle(.white)
                .contentTransition(reduceMotion ? .identity : .symbolEffect(.replace))
                .frame(width: 26 * s, height: 18 * s).contentShape(Rectangle())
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
    /// The colors of the fill, taken from the art; nil for plain white.
    var tint: [Color]? = nil
    @Environment(\.panelScale) private var s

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
        return HStack(spacing: 6 * s) {
            Text(Self.clock(elapsed))
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.2))
                    Capsule()
                        .fill(tint.map { AnyShapeStyle(LinearGradient(colors: $0, startPoint: .leading, endPoint: .trailing)) }
                              ?? AnyShapeStyle(.white))
                        .frame(width: geometry.size.width * fraction)
                }
            }
            .frame(height: 4 * s)
            Text(Self.clock(nowPlaying.durationSeconds ?? 0))
        }
        .font(.system(size: 10 * s).monospacedDigit())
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

/// Two soft blobs in the art's colors that drift slowly behind the player. Still when `animates`
/// is false (Reduce Motion).
private struct AmbientBackdrop: View {
    let colors: [Color]
    let animates: Bool
    @State private var drifted = false

    var body: some View {
        ZStack {
            RadialGradient(colors: [colors[0].opacity(0.45), .clear],
                           center: drifted ? UnitPoint(x: 0.1, y: 0.95) : UnitPoint(x: 0.3, y: 1.0),
                           startRadius: 0, endRadius: 190)
            RadialGradient(colors: [colors[1].opacity(0.4), .clear],
                           center: drifted ? UnitPoint(x: 0.95, y: 0.1) : UnitPoint(x: 0.7, y: 0.0),
                           startRadius: 0, endRadius: 170)
        }
        .animation(animates ? .easeInOut(duration: 8).repeatForever(autoreverses: true) : nil, value: drifted)
        .onAppear { if animates { drifted = true } }
        .allowsHitTesting(false)
    }
}
