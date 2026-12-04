import FNotchCore
import SwiftUI

private let coral = Color(red: 1, green: 0.54, blue: 0.40)
private let violet = Color(red: 0.49, green: 0.42, blue: 1)
private let teal = Color(red: 0.18, green: 0.78, blue: 0.71)

/// Clock and date on the left, resting wave on the right. A drifting glow sits behind
/// them in the Translucent Style; the other Styles stay pure black.
struct IdleView: View {
    let choice: IdleChoice
    let style: Style
    var song: LastSong?
    var artwork: NSImage?
    var isResuming = false
    /// False when the Panel draws the glow itself, across a wider area.
    var drawsGlow = true
    var resume: () -> Void = {}
    @Environment(\.panelScale) private var s

    var body: some View {
        HStack {
            if choice.showsClock {
                TimelineView(.everyMinute) { context in
                    VStack(alignment: .leading, spacing: 0) {
                        Text(context.date, format: .dateTime.hour().minute())
                            .font(.system(size: 38 * s, weight: .semibold))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            .foregroundStyle(.white)
                        Text(context.date, format: .dateTime.weekday(.wide).day().month(.wide))
                            .font(.system(size: 12 * s))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .foregroundStyle(.white.opacity(0.75))
                    }
                }
            }
            if choice.showsClock && choice.showsWave { Spacer(minLength: 8 * s) }
            if let song {
                ResumeSong(song: song, artwork: artwork, isResuming: isResuming,
                           showsColor: style.showsColor, resume: resume)
                    .layoutPriority(1)
            } else if choice.showsWave {
                RestingWave(showsColor: style.showsColor)
            }
        }
        .padding(.horizontal, 26 * s)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { if drawsGlow && style.showsGlow { Glow() } }
    }
}

/// The last song with a play button, in the resting wave's place.
private struct ResumeSong: View {
    let song: LastSong
    let artwork: NSImage?
    let isResuming: Bool
    let showsColor: Bool
    let resume: () -> Void
    @Environment(\.panelScale) private var s

    private var byArtist: String { song.artist.map { " by \($0)" } ?? "" }

    // Always shows the cover: the play button sits on it, the text truncates beneath.
    var body: some View {
        VStack(spacing: 4 * s) {
            Button(action: resume) {
                Artwork(image: artwork, side: 72 * s)
                    .grayscale(showsColor ? 0 : 1)
                    .overlay {
                        Circle().fill(.black.opacity(0.55))
                            .frame(width: 34 * s, height: 34 * s)
                            .overlay {
                                if isResuming {
                                    ProgressView().controlSize(.small).colorScheme(.dark)
                                        .scaleEffect(0.7 * s)
                                } else {
                                    Image(systemName: "play.fill").font(.system(size: 12 * s))
                                        .foregroundStyle(.white)
                                }
                            }
                    }
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(isResuming)
            .accessibilityLabel("\(isResuming ? "Resuming" : "Resume") \(song.title)\(byArtist) on YouTube Music")
            VStack(spacing: 1) {
                Text(song.title)
                    .font(.system(size: 11 * s, weight: .semibold))
                    .foregroundStyle(.white)
                Text(song.artistText)
                    .font(.system(size: 9 * s))
                    .foregroundStyle(.white.opacity(0.7))
            }
            .lineLimit(1)
            .truncationMode(.tail)
            .multilineTextAlignment(.center)
            .frame(maxWidth: 100 * s)
            .accessibilityHidden(true)
        }
        .fixedSize()
    }
}

private struct RestingWave: View {
    let showsColor: Bool
    @State private var low = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let bars = 15
    @Environment(\.panelScale) private var s

    var body: some View {
        HStack(spacing: 4 * s) {
            ForEach(0..<bars, id: \.self) { index in
                let arc = sin(.pi * (Double(index) + 0.5) / Double(bars))
                Capsule()
                    .fill(LinearGradient(colors: showsColor ? [coral, violet] : [.white],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(width: 5 * s, height: (8 + 32 * arc * (index.isMultiple(of: 2) ? 1 : 0.6)) * s)
                    .scaleEffect(y: low ? 0.4 : 1)
                    .animation(.easeInOut(duration: 1.2).repeatForever().delay(Double(index) * 0.13),
                               value: low)
            }
        }
        .onAppear { low = !reduceMotion }
    }
}

struct Glow: View {
    @State private var shifted = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            blob(coral, at: UnitPoint(x: 0.15, y: 1))
            blob(violet, at: UnitPoint(x: 0.6, y: 1.15))
            blob(teal, at: UnitPoint(x: 0.95, y: 0.75))
        }
        .opacity(0.45)
        .scaleEffect(shifted ? 1.12 : 1)
        .offset(x: shifted ? 24 : 0)
        .animation(.easeInOut(duration: 9).repeatForever(), value: shifted)
        .onAppear { shifted = !reduceMotion }
    }

    // Radial gradients are already soft, which avoids an expensive blur filter.
    private func blob(_ color: Color, at center: UnitPoint) -> some View {
        RadialGradient(colors: [color, color.opacity(0)], center: center, startRadius: 0, endRadius: 150)
    }
}
