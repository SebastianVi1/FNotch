import FNotchCore
import SwiftUI

struct PanelView: View {
    let model: PanelModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let open = model.isOpen
        // With Reduce Motion the shape never resizes; it only fades in and out.
        let drawnOpen = open || reduceMotion
        let size = drawnOpen ? PanelGeometry.openSize : model.notchSize
        let radius: CGFloat = drawnOpen ? 30 : 10
        let shape = UnevenRoundedRectangle(bottomLeadingRadius: radius, bottomTrailingRadius: radius,
                                           style: .continuous)

        ZStack(alignment: .top) {
            shape.fill(.black)
            // Removed while closed, so its animations cost nothing.
            if open {
                IdleView()
                    .padding(.top, model.notchSize.height)
                    .frame(width: PanelGeometry.openSize.width, height: PanelGeometry.openSize.height)
                    .transition(.opacity)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .top)
        .clipShape(shape)
        .animation(reduceMotion ? nil : .spring(response: 0.38, dampingFraction: open ? 0.74 : 0.9),
                   value: open)
        // The physical Notch already covers this area, so draw nothing while closed.
        .opacity(open ? 1 : 0)
        .animation(reduceMotion ? .easeInOut(duration: 0.2)
                                : (open ? nil : .linear(duration: 0.05).delay(0.35)),
                   value: open)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
    }
}
