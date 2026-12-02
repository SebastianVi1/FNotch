import CoreGraphics

/// Screen-coordinate rectangles for the Notch and the open Panel (origin bottom-left).
public struct PanelGeometry: Equatable, Sendable {
    public static let defaultOpenSize = CGSize(width: 440, height: 190)
    /// Sizes the user can choose; the smallest still fits the Idle view and the player.
    public static let widthRange: ClosedRange<CGFloat> = 400...800
    public static let heightRange: ClosedRange<CGFloat> = 190...400

    public let notch: CGRect
    public let open: CGRect

    public init(screen: CGRect, notchSize: CGSize, openSize: CGSize = defaultOpenSize) {
        func topCentered(_ size: CGSize) -> CGRect {
            CGRect(x: screen.midX - size.width / 2, y: screen.maxY - size.height,
                   width: size.width, height: size.height)
        }
        notch = topCentered(notchSize)
        open = topCentered(openSize)
    }

    /// Whether the pointer counts as over the Panel in its current state.
    public func isHovering(_ point: CGPoint, isOpen: Bool) -> Bool {
        let area = isOpen ? open : notch
        // The pointer can rest exactly on the top edge, which `contains` would exclude.
        return point.x >= area.minX && point.x <= area.maxX
            && point.y >= area.minY && point.y <= area.maxY
    }
}
