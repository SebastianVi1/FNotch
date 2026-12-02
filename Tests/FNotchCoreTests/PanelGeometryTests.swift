import CoreGraphics
import Testing
@testable import FNotchCore

private let geometry = PanelGeometry(screen: CGRect(x: 0, y: 0, width: 1512, height: 982),
                                     notchSize: CGSize(width: 185, height: 32))

@Test func panelHangsFromTheTopCenter() {
    #expect(geometry.notch.midX == 756)
    #expect(geometry.notch.maxY == 982)
    #expect(geometry.open.midX == 756)
    #expect(geometry.open.maxY == 982)
}

@Test func pointerOnTheTopEdgeCounts() {
    #expect(geometry.isHovering(CGPoint(x: 756, y: 982), isOpen: false))
}

@Test func openPanelHasALargerHoverArea() {
    let below = CGPoint(x: 756, y: 850)
    #expect(!geometry.isHovering(below, isOpen: false))
    #expect(geometry.isHovering(below, isOpen: true))
}

@Test func aChosenSizeHangsFromTheTopCenterAndMovesTheHoverArea() {
    let large = PanelGeometry(screen: CGRect(x: 0, y: 0, width: 1512, height: 982),
                              notchSize: CGSize(width: 185, height: 32),
                              openSize: CGSize(width: 800, height: 400))
    #expect(large.open == CGRect(x: 356, y: 582, width: 800, height: 400))
    #expect(large.isHovering(CGPoint(x: 400, y: 600), isOpen: true))
    #expect(large.notch == geometry.notch)
}
