import CoreGraphics

/// The closed Notch's side pill: the art on the left and, on the right, the wave or, while the
/// pointer is over it, the playback buttons. Both sides are the same width, so the pill stays
/// centred on the Notch. Narrow while only the wave shows; wide while the buttons show.
/// Kept here so the drawing and the hover area always agree.
public enum SideLayout {
    /// Width of the wave at scale 1.
    public static let waveWidth: CGFloat = 16
    /// Width of the three playback buttons at scale 1.
    public static let controlsWidth: CGFloat = 60

    /// Side of the art, for a Notch this tall.
    public static func side(notchHeight: CGFloat) -> CGFloat { max(16, notchHeight - 12) }

    /// The width of each side of the pill: the art or the wave, and the buttons when `expanded`.
    public static func slot(notchHeight: CGFloat, scale: CGFloat, expanded: Bool) -> CGFloat {
        let content = expanded ? controlsWidth : waveWidth
        return max(side(notchHeight: notchHeight), content * scale)
    }

    /// The right side in screen coordinates (origin bottom-left), for the Notch rectangle.
    public static func sideRect(notch: CGRect, scale: CGFloat, expanded: Bool) -> CGRect {
        CGRect(x: notch.maxX, y: notch.minY,
               width: slot(notchHeight: notch.height, scale: scale, expanded: expanded),
               height: notch.height)
    }
}
