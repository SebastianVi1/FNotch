import AVFoundation
import AppKit
import CoreImage
import FNotchCore
import SwiftUI

/// What the Mirror column shows. Plain state, so previews need no camera.
enum MirrorDisplay: Equatable {
    /// Not asked for: a camera icon and "Mirror".
    case rest
    case starting
    case running
    case denied
    case unavailable
}

/// The Mirror column of the open Panel, wired to the model. The camera preview exists only
/// while the camera is running; this view never starts or stops the camera.
struct MirrorView: View {
    let model: PanelModel

    var body: some View {
        MirrorColumn(display: display, session: model.camera.session,
                     showsColor: model.style.showsColor, toggle: model.toggleMirror,
                     openCameraSettings: Self.openCameraSettings)
    }

    private var display: MirrorDisplay {
        guard model.showsMirror else { return .rest }
        switch model.camera.state {
        case .off, .starting: return .starting
        case .running: return .running
        case .denied: return .denied
        case .unavailable: return .unavailable
        }
    }

    private static func openCameraSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera") {
            NSWorkspace.shared.open(url)
        }
    }
}

/// The column itself: a rounded tile that clears the Panel's bottom corner. A click turns
/// the Mirror on from rest, and off from every other state.
struct MirrorColumn: View {
    let display: MirrorDisplay
    /// Needed only while running; previews leave it out and get a placeholder.
    var session: AVCaptureSession?
    var showsColor = true
    var toggle: () -> Void = {}
    var openCameraSettings: () -> Void = {}
    @Environment(\.panelScale) private var s

    var body: some View {
        tile
            .clipShape(RoundedRectangle(cornerRadius: 12 * s, style: .continuous))
            // Kept well inside the Panel's 44-point bottom corner.
            .padding(.leading, 12 * s)
            .padding(.trailing, 16 * s)
            .padding(.top, 4 * s)
            .padding(.bottom, 14 * s)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var tile: some View {
        switch display {
        case .rest:
            Button(action: toggle) {
                VStack(spacing: 6 * s) {
                    Image(systemName: "web.camera").font(.system(size: 24 * s))
                    Text("Mirror").font(.system(size: 11 * s, weight: .semibold))
                }
                .foregroundStyle(.white.opacity(0.8))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.white.opacity(0.07))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Mirror")
            .accessibilityHint("Shows the camera")
        case .starting:
            Button(action: toggle) {
                ProgressView().controlSize(.small).colorScheme(.dark).scaleEffect(s)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.white.opacity(0.07))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Starting Mirror")
            .accessibilityHint("Turns the Mirror off")
        case .running:
            Button(action: toggle) {
                Group {
                    if let session {
                        CameraPreview(session: session, showsColor: showsColor, cornerRadius: 12 * s)
                    } else {
                        LinearGradient(colors: [.gray, .black],
                                       startPoint: .top, endPoint: .bottom)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Mirror, showing the camera")
            .accessibilityHint("Turns the camera off")
        case .denied:
            message("Camera access is off") {
                Button(action: openCameraSettings) {
                    Text("Camera settings")
                        .font(.system(size: 10 * s, weight: .semibold))
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .padding(.horizontal, 8 * s).padding(.vertical, 4 * s)
                        .background(.white.opacity(0.18), in: Capsule())
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open camera settings in System Settings")
            }
        case .unavailable:
            message("Camera unavailable") { EmptyView() }
        }
    }

    /// A short message. A click anywhere on the tile turns the Mirror off; an optional button
    /// sits on top of it, so the two buttons are siblings, never nested.
    private func message<Extra: View>(_ text: String, @ViewBuilder extra: () -> Extra) -> some View {
        ZStack {
            Button(action: toggle) {
                Color.white.opacity(0.07)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(text)
            .accessibilityHint("Turns the Mirror off")
            VStack(spacing: 8 * s) {
                Text(text)
                    .font(.system(size: 10 * s))
                    .foregroundStyle(.white.opacity(0.75))
                    .multilineTextAlignment(.center)
                    .lineLimit(2).minimumScaleFactor(0.8)
                    .padding(.horizontal, 4 * s)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                extra()
            }
        }
    }
}

/// The live image: an AVCaptureVideoPreviewLayer filling the view, mirrored like a mirror.
/// It only displays what the running session sees; it never starts or stops the camera.
private struct CameraPreview: NSViewRepresentable {
    let session: AVCaptureSession
    let showsColor: Bool
    let cornerRadius: CGFloat

    func makeNSView(context: Context) -> PreviewView {
        let view = PreviewView(session: session)
        view.apply(showsColor: showsColor, cornerRadius: cornerRadius)
        return view
    }

    func updateNSView(_ view: PreviewView, context: Context) {
        view.apply(showsColor: showsColor, cornerRadius: cornerRadius)
        view.mirror()
    }
}

private final class PreviewView: NSView {
    private let preview: AVCaptureVideoPreviewLayer
    private var isGray = false

    init(session: AVCaptureSession) {
        preview = AVCaptureVideoPreviewLayer(session: session)
        super.init(frame: .zero)
        preview.videoGravity = .resizeAspectFill
        preview.masksToBounds = true
        layer = preview
        wantsLayer = true
        layerUsesCoreImageFilters = true
        mirror()
    }

    required init?(coder: NSCoder) { nil }

    /// Every click goes to the SwiftUI button underneath, including the first one in the
    /// non-activating Panel.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// Black and white is a saturation-0 Core Image filter on the layer itself; color is no filter.
    func apply(showsColor: Bool, cornerRadius: CGFloat) {
        preview.cornerRadius = cornerRadius
        preview.masksToBounds = true
        guard isGray == showsColor else { return }
        isGray = !showsColor
        if showsColor {
            preview.filters = nil
        } else if let filter = CIFilter(name: "CIColorControls") {
            filter.setValue(0.0, forKey: kCIInputSaturationKey)
            preview.filters = [filter]
        }
    }

    /// The connection exists only once the session has an input, so this is tried again
    /// whenever the view updates or lays out. Mirroring is set here and nowhere else.
    func mirror() {
        guard let connection = preview.connection, connection.isVideoMirroringSupported else { return }
        connection.automaticallyAdjustsVideoMirroring = false
        connection.isVideoMirrored = true
    }

    override func layout() {
        super.layout()
        mirror()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        mirror()
    }
}
