import CoreGraphics

/// Screen-coordinate rectangles for the Notch and the open Panel (origin bottom-left).
public struct PanelGeometry: Equatable, Sendable {
    public static let openSize = CGSize(width: 440, height: 190)

    public let notch: CGRect
    public let open: CGRect

    public init(screen: CGRect, notchSize: CGSize) {
        func topCentered(_ size: CGSize) -> CGRect {
            CGRect(x: screen.midX - size.width / 2, y: screen.maxY - size.height,
                   width: size.width, height: size.height)
        }
        notch = topCentered(notchSize)
        open = topCentered(Self.openSize)
    }

    /// Whether the pointer counts as over the Panel in its current state.
    public func isHovering(_ point: CGPoint, isOpen: Bool) -> Bool {
        let area = isOpen ? open : notch
        // The pointer can rest exactly on the top edge, which `contains` would exclude.
        return point.x >= area.minX && point.x <= area.maxX
            && point.y >= area.minY && point.y <= area.maxY
    }
}
