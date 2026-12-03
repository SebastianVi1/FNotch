import FNotchCore
import SwiftUI

struct PanelView: View {
    let model: PanelModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let open = model.isOpen
        // With Reduce Motion the shape never resizes; it only fades in and out.
        let drawnOpen = open || reduceMotion
        let size = drawnOpen ? model.panelSize.size : model.notchSize
        let radius: CGFloat = drawnOpen ? 30 : 10
        let shape = UnevenRoundedRectangle(bottomLeadingRadius: radius, bottomTrailingRadius: radius,
                                           style: .continuous)

        ZStack(alignment: .top) {
            shape.fill(model.style == .translucent ? AnyShapeStyle(translucent) : AnyShapeStyle(.black))
            // Removed while closed, so its animations cost nothing.
            if open {
                PanelContentView(model: model)
                    .environment(\.panelScale, model.scale)
                    .padding(.top, model.notchSize.height)
                    .frame(width: model.panelSize.size.width, height: model.panelSize.size.height)
                    .transition(.opacity)
                Button { SettingsWindow.shared.show() } label: {
                    Image(systemName: "gearshape.fill").foregroundStyle(.white.opacity(0.7)).padding(10)
                }
                .buttonStyle(.plain)
                .frame(width: model.panelSize.size.width, height: model.panelSize.size.height,
                       alignment: .bottomTrailing)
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
        // Outside the fade above: it is drawn only while closed.
        .background(alignment: .top) { besideNotch }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
    }

    /// Art on the left and a decorative equalizer on the right of the closed Notch. Removed
    /// from the view tree when not shown, so nothing animates while it is hidden. It fades in
    /// only after the shape behind it has shrunk (it would show through the translucent
    /// Style), and fades out at once when the Panel opens; Reduce Motion gets a plain fade.
    private var besideNotch: some View {
        let fadeIn: Animation = reduceMotion ? .easeInOut(duration: 0.2).delay(0.2)
                                             : .easeIn(duration: 0.15).delay(0.4)
        let fadeOut: Animation = .easeOut(duration: reduceMotion ? 0.2 : 0.1)
        return Group {
            if model.showsBesideNotch {
                let side = max(16, model.notchSize.height - 12)
                HStack(spacing: 0) {
                    BesideArt(image: model.artwork, side: side)
                        .grayscale(model.style.showsColor ? 0 : 1)
                    Spacer(minLength: model.notchSize.width)
                    EqualizerView(animating: !reduceMotion && model.isPlaying)
                        .frame(width: side, height: side)
                }
                .padding(.horizontal, 8)
                .frame(width: model.notchSize.width + 2 * (side + 8), height: model.notchSize.height)
                .background(UnevenRoundedRectangle(bottomLeadingRadius: 10, bottomTrailingRadius: 10,
                                                   style: .continuous).fill(.black))
                .transition(.opacity)
                .accessibilityHidden(true)
            }
        }
        .animation(model.showsBesideNotch ? fadeIn : fadeOut, value: model.showsBesideNotch)
    }

    /// Solid black beside the Notch, so the two read as one shape, then fading to see-through.
    private var translucent: LinearGradient {
        let solid = min(0.5, model.notchSize.height / model.panelSize.size.height)
        return LinearGradient(stops: [.init(color: .black, location: 0),
                                      .init(color: .black, location: solid),
                                      .init(color: .black.opacity(0.55), location: min(1, solid + 0.3)),
                                      .init(color: .black.opacity(0.55), location: 1)],
                              startPoint: .top, endPoint: .bottom)
    }
}
