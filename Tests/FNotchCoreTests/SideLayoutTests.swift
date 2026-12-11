import CoreGraphics
import Testing
@testable import FNotchCore

/// The notch on a 14-inch screen: 185 x 32, centred at the top.
private let notch = CGRect(x: 663.5, y: 950, width: 185, height: 32)

@Test func theRightSideStartsAtTheNotchsRightEdge() {
    for expanded in [false, true] {
        let rect = SideLayout.sideRect(notch: notch, scale: 1, expanded: expanded)
        #expect(rect.minX == notch.maxX)
        #expect(rect.minY == notch.minY)
        #expect(rect.height == notch.height)
    }
}

@Test func thePillIsSymmetricAroundTheNotchInBothStates() {
    for scale: CGFloat in [1, 1.2] {
        for expanded in [false, true] {
            let slot = SideLayout.slot(notchHeight: notch.height, scale: scale, expanded: expanded)
            let pillRight = notch.midX + (notch.width + 2 * (slot + 8)) / 2
            let rect = SideLayout.sideRect(notch: notch, scale: scale, expanded: expanded)
            #expect(rect.maxX == pillRight - 8)
        }
    }
}

@Test func theNarrowPillHasNoRoomForButtons() {
    // Only the art and the wave: no extra black space while the buttons are not showing.
    let side = SideLayout.side(notchHeight: notch.height)
    #expect(SideLayout.slot(notchHeight: notch.height, scale: 1, expanded: false) == side)
}

@Test func theExpandedPillFitsTheButtons() {
    let slot = SideLayout.slot(notchHeight: notch.height, scale: 1, expanded: true)
    #expect(slot >= SideLayout.controlsWidth)
    let narrow = SideLayout.sideRect(notch: notch, scale: 1, expanded: false)
    let wide = SideLayout.sideRect(notch: notch, scale: 1, expanded: true)
    #expect(wide.maxX >= narrow.maxX)
}
