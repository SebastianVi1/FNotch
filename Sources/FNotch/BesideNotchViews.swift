import AppKit
import QuartzCore
import SwiftUI

/// Small album art beside the closed Notch.
struct BesideArt: View {
    let image: NSImage?
    let side: CGFloat

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image).resizable().scaledToFill()
            } else {
                ZStack {
                    Color.white.opacity(0.15)
                    Image(systemName: "music.note").font(.system(size: side * 0.5))
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
    }
}

/// A decorative equalizer: four bars that bounce on their own. It never looks at the audio.
///
/// The bounce is a Core Animation animation, which the system draws without waking the app
/// each frame, so it costs next to no CPU. Still (no animations at all) when `animating` is
/// false, as under Reduce Motion or while paused.
struct EqualizerView: NSViewRepresentable {
    let animating: Bool

    func makeNSView(context: Context) -> EqualizerNSView { EqualizerNSView() }

    func updateNSView(_ view: EqualizerNSView, context: Context) {
        view.setAnimating(animating)
    }
}

final class EqualizerNSView: NSView {
    private static let restingHeights: [CGFloat] = [0.45, 0.7, 0.35, 0.6]
    private static let durations: [CFTimeInterval] = [0.55, 0.41, 0.67, 0.49]
    private let bars = (0..<4).map { _ in CALayer() }
    private var animating = false

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.masksToBounds = false
        for bar in bars {
            bar.backgroundColor = NSColor.white.withAlphaComponent(0.85).cgColor
            bar.cornerRadius = 1
            layer?.addSublayer(bar)
        }
    }

    required init?(coder: NSCoder) { fatalError() }

    override func layout() {
        super.layout()
        let count = CGFloat(bars.count)
        let gap: CGFloat = 2
        let width = max(1, (bounds.width - gap * (count - 1)) / count)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for (index, bar) in bars.enumerated() {
            // Full height, anchored at the bottom; scaling in y makes it bounce.
            bar.anchorPoint = CGPoint(x: 0.5, y: 0)
            bar.bounds = CGRect(x: 0, y: 0, width: width, height: bounds.height)
            bar.position = CGPoint(x: CGFloat(index) * (width + gap) + width / 2, y: 0)
            if !animating { bar.transform = CATransform3DMakeScale(1, Self.restingHeights[index], 1) }
        }
        CATransaction.commit()
    }

    func setAnimating(_ on: Bool) {
        guard on != animating else { return }
        animating = on
        for (index, bar) in bars.enumerated() {
            bar.removeAnimation(forKey: "bounce")
            if on {
                let bounce = CABasicAnimation(keyPath: "transform.scale.y")
                bounce.fromValue = 0.2
                bounce.toValue = 1.0
                bounce.duration = Self.durations[index]
                bounce.autoreverses = true
                bounce.repeatCount = .infinity
                bounce.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                bar.add(bounce, forKey: "bounce")
            } else {
                bar.transform = CATransform3DMakeScale(1, Self.restingHeights[index], 1)
            }
        }
    }
}
