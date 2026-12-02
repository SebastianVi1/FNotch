import FNotchCore
import SwiftUI

struct PanelView: View {
    let model: PanelModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let open = model.isOpen
        let size = open ? PanelGeometry.openSize : model.notchSize
        let radius: CGFloat = open ? 30 : 10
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
        // The physical Notch already covers this area, so draw nothing while closed.
        .opacity(open ? 1 : 0)
        .animation(open ? nil : .linear(duration: 0.05).delay(0.35), value: open)
        .animation(reduceMotion ? .easeOut(duration: 0.15)
                                : .spring(response: 0.38, dampingFraction: open ? 0.74 : 0.9),
                   value: open)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
    }
}
