import CoreGraphics

/// A window on screen, as the system's window list reports it.
public struct OnScreenWindow: Equatable, Sendable {
    public let ownerPID: Int32
    public let bounds: CGRect
    /// Normal app windows are on layer 0; the menu bar, Dock and desktop are on other layers.
    public let layer: Int

    public init(ownerPID: Int32, bounds: CGRect, layer: Int) {
        self.ownerPID = ownerPID
        self.bounds = bounds
        self.layer = layer
    }
}

public enum FullScreenRule {
    /// True when a normal window of another app covers the whole display, as a full-screen video
    /// or Netflix does. FNotch's own windows never count.
    public static func someOtherAppCovers(_ display: CGRect, in windows: [OnScreenWindow], ownPID: Int32) -> Bool {
        windows.contains { window in
            window.layer == 0
                && window.ownerPID != ownPID
                && abs(window.bounds.minX - display.minX) < 1
                && abs(window.bounds.minY - display.minY) < 1
                && abs(window.bounds.width - display.width) < 1
                && abs(window.bounds.height - display.height) < 1
        }
    }
}
