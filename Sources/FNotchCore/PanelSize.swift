import CoreGraphics

/// The size of the open Panel.
public enum PanelSize: String, CaseIterable, Sendable {
    case small
    case medium

    // Change these to try other sizes; content scales with the width.
    public var size: CGSize {
        switch self {
        case .small: CGSize(width: 400, height: 154)
        case .medium: CGSize(width: 480, height: 178)
        }
    }

    /// How much bigger than `.small` the Panel is, by width.
    public var scale: CGFloat { size.width / PanelSize.small.size.width }

    /// The width of the Mirror column, which grows with the Panel.
    public var mirrorWidth: CGFloat { 130 * scale }

    /// The size of the open Panel, wider by the Mirror column while that is added.
    public func openSize(mirror: Bool) -> CGSize {
        CGSize(width: size.width + (mirror ? mirrorWidth : 0), height: size.height)
    }
}
