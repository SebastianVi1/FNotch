import AppKit
import FNotchCore
import SwiftUI

struct PanelView: View {
    let model: PanelModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let open = model.isOpen
        // With Reduce Motion the shape never resizes; it only fades in and out.
        let drawnOpen = open || reduceMotion
        let size = drawnOpen ? model.openSize : model.notchSize
        let radius: CGFloat = drawnOpen ? 44 * model.scale : 10
        let shape = UnevenRoundedRectangle(bottomLeadingRadius: radius, bottomTrailingRadius: radius,
                                           style: .continuous)

        ZStack(alignment: .top) {
            shape.fill(model.style == .translucent ? AnyShapeStyle(translucent) : AnyShapeStyle(.black))
            // Removed while closed, so its animations cost nothing.
            if open {
                content
                    .environment(\.panelScale, model.scale)
                    .padding(.top, model.notchSize.height)
                    .frame(width: model.openSize.width, height: model.openSize.height)
                    .transition(.opacity)
                topStrip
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

    /// The player or Idle view at the Panel size, then a divider and a column for each added
    /// Widget, in the order set in Settings, each taking exactly its width. With any Widget, the
    /// Idle view's glow is drawn once across the whole Panel, so it does not end at a divider.
    /// The page of the open Panel the navbar chose. Home has the Widgets; the others take
    /// the whole Panel below the navbar.
    private var content: some View {
        ZStack {
            switch model.section {
            case .home:
                homeContent
            case .airDrop:
                AirDropView(send: model.sendAirDrop)
                    .frame(width: model.openSize.width, height: model.openSize.height - model.notchSize.height)
            case .localSend:
                LocalSendView(service: model.localSend, isOpen: model.isOpen)
                    .frame(width: model.openSize.width, height: model.openSize.height - model.notchSize.height)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: model.section)
    }

    /// The player or Idle view with the added Widgets.
    private var homeContent: some View {
        let width = model.panelSize.size.width
        let added = model.widgetOrder.filter { model.isAdded($0) }
        return ZStack {
            if !added.isEmpty, case .idle = model.content, model.style.showsGlow {
                Glow()
            }
            HStack(spacing: 0) {
                PanelContentView(model: model, drawsGlow: added.isEmpty)
                    .frame(width: width)
                ForEach(added, id: \.self) { widget in
                    widgetColumn(widget)
                }
            }
        }
    }

    /// The column of one added Widget, with its divider.
    @ViewBuilder
    private func widgetColumn(_ widget: Widget) -> some View {
        switch widget {
        case .mirror:
            column(width: model.panelSize.mirrorWidth) { MirrorView(model: model) }
        case .calendar:
            column(width: model.panelSize.calendarWidth) { CalendarView(model: model) }
        case .pomodoro:
            column(width: model.panelSize.pomodoroWidth) { PomodoroView(model: model) }
        case .clipboardNotes:
            column(width: model.panelSize.clipboardWidth) { ClipboardNotesView(model: model) }
        }
    }

    /// A divider and a Widget's column, which together take exactly `width`.
    private func column<Column: View>(width: CGFloat, @ViewBuilder _ column: () -> Column) -> some View {
        HStack(spacing: 0) {
            Rectangle().fill(.white.opacity(0.12))
                .frame(width: 1)
                .padding(.vertical, 12 * model.scale)
                .accessibilityHidden(true)
            column()
                .frame(width: width - 1)
        }
        .frame(width: width)
    }

    /// Side inset shared with the content below.
    private var inset: CGFloat { 26 * model.scale }

    /// Room at the right of the top strip kept clear of the close button.
    private var textTrailing: CGFloat { 32 * model.scale }

    /// Width free on each side of the physical Notch in the top strip.
    private var sideRoom: CGFloat { max(0, (model.openSize.width - model.notchSize.width) / 2) }

    /// The navbar left of the physical Notch, and, while a track is shown, the time right of it.
    private var topStrip: some View {
        HStack(spacing: 0) {
            navBar
                .padding(.leading, max(0, inset - 4 * model.scale))
                .frame(width: sideRoom, alignment: .leading)
            Spacer(minLength: 0).frame(width: model.notchSize.width)
            ZStack(alignment: .trailing) {
                if model.subtitlePlacement == .beside, let line = model.subtitle {
                    insideText(line)
                } else if case .nowPlaying = model.content {
                    clock
                }
            }
            .frame(width: sideRoom, alignment: .trailing)
        }
        .frame(width: model.openSize.width, height: model.notchSize.height, alignment: .leading)
        .overlay(alignment: .trailing) {
            closeButton
                .padding(.trailing, 8 * model.scale)
        }
        .transition(.opacity)
    }

    /// The X at the top right of the open Panel: quits FNotch.
    private var closeButton: some View {
        Button { NSApp.terminate(nil) } label: {
            Image(systemName: "xmark")
                .font(.system(size: 10 * model.scale, weight: .bold))
                .foregroundStyle(.white.opacity(0.75))
                .frame(width: 20 * model.scale, height: 20 * model.scale)
                .background(Circle().fill(.white.opacity(0.12)))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Quit FNotch")
        .help("Quit FNotch")
    }

    /// One button per section, then the gear, which opens Settings (it is an action, not a section).
    private var navBar: some View {
        HStack(spacing: 2 * model.scale) {
            ForEach(PanelSection.allCases, id: \.self) { section in
                navButton(section.title, icon: icon(for: section), selected: model.section == section) {
                    model.showSection(section)
                }
            }
            Rectangle().fill(.white.opacity(0.15))
                .frame(width: 1, height: 12 * model.scale)
                .padding(.horizontal, 2 * model.scale)
                .accessibilityHidden(true)
            navButton("Settings", icon: "gearshape.fill", selected: false) { SettingsWindow.shared.show() }
        }
    }

    private func icon(for section: PanelSection) -> String {
        switch section {
        case .home: "house.fill"
        case .airDrop: "dot.radiowaves.left.and.right"
        case .localSend: "paperplane.fill"
        }
    }

    private func navButton(_ title: String, icon: String, selected: Bool,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 12 * model.scale, weight: .semibold))
                .foregroundStyle(.white.opacity(selected ? 1 : 0.55))
                .frame(width: 24 * model.scale, height: 22 * model.scale)
                .background(Capsule().fill(.white.opacity(selected ? 0.15 : 0)))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// The track's title and artist inside the open Panel, right of the physical Notch where the
    /// clock sits. Same placement as the clock.
    private func insideText(_ line: String) -> some View {
        Text(line)
            .font(.system(size: 11 * model.scale, weight: .medium))
            .foregroundStyle(.white.opacity(0.8))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(maxWidth: max(0, sideRoom - textTrailing - 4 * model.scale), alignment: .trailing)
            .padding(.trailing, textTrailing)
            .allowsHitTesting(false)
    }

    /// The time right of the physical Notch, kept clear of it.
    private var clock: some View {
        TimelineView(.everyMinute) { context in
            Text(context.date, format: .dateTime.hour().minute())
                .font(.system(size: 13 * model.scale, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(.white.opacity(0.75))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: max(0, sideRoom - textTrailing - 4 * model.scale), alignment: .trailing)
        .padding(.trailing, textTrailing)
        .allowsHitTesting(false)
    }

    /// Art on the left and a decorative equalizer on the right of the closed Notch. A subtitle
    /// set to show below the Notch gets its own line under it. Removed from the view tree when not shown, so nothing
    /// animates while it is hidden. It fades in only after the shape behind it has shrunk (it
    /// would show through the translucent Style), and fades out at once when the Panel opens;
    /// Reduce Motion gets a plain fade.
    private var besideNotch: some View {
        let fadeIn: Animation = reduceMotion ? .easeInOut(duration: 0.2).delay(0.2)
                                             : .easeIn(duration: 0.15).delay(0.4)
        let fadeOut: Animation = .easeOut(duration: reduceMotion ? 0.2 : 0.1)
        return Group {
            if model.showsBesideNotch {
                let side = SideLayout.side(notchHeight: model.notchSize.height)
                let slot = SideLayout.slot(notchHeight: model.notchSize.height, scale: model.scale,
                                           expanded: model.sideHovered)
                let below = model.subtitlePlacement == .below ? model.subtitle : nil
                ZStack(alignment: .top) {
                    HStack(spacing: 0) {
                        BesideArt(image: model.artwork, side: side)
                            .grayscale(model.style.showsColor ? 0 : 1)
                            .frame(width: slot, alignment: .trailing)
                        Spacer(minLength: model.notchSize.width)
                        SideControls(isPlaying: model.isPlaying, send: model.send, scale: model.scale,
                                     hovered: model.sideHovered, height: side)
                            .frame(width: slot, height: model.notchSize.height, alignment: .leading)
                    }
                    .padding(.horizontal, 8)
                    .frame(width: model.notchSize.width + 2 * (slot + 8), height: model.notchSize.height)
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.15), value: model.sideHovered)
                    .background(UnevenRoundedRectangle(bottomLeadingRadius: 10, bottomTrailingRadius: 10,
                                                       style: .continuous).fill(.black))
                    if let below {
                        belowLine(fallback: below)
                            .padding(.horizontal, 10 * model.scale)
                            .padding(.vertical, 4 * model.scale)
                            .frame(maxWidth: 240 * model.scale)
                            .background(Capsule().fill(.black))
                            .padding(.top, model.notchSize.height + 4 * model.scale)
                    }
                }
                .transition(.opacity)
                .accessibilityHidden(true)
            }
        }
        .animation(model.showsBesideNotch ? fadeIn : fadeOut, value: model.showsBesideNotch)
    }

    /// The line under the closed Notch: the lyric for this moment of the song, or the title and
    /// artist when no lyrics are known. While the song plays it is redrawn a few times a second,
    /// so the lyric follows the song.
    @ViewBuilder
    private func belowLine(fallback: String) -> some View {
        if model.isPlaying {
            TimelineView(.periodic(from: .now, by: 0.2)) { context in
                belowText(at: context.date, fallback: fallback)
            }
        } else {
            belowText(at: .now, fallback: fallback)
        }
    }

    private func belowText(at date: Date, fallback: String) -> some View {
        var line = fallback
        if let lyrics = model.lyrics, case .nowPlaying(let track) = model.content,
           let elapsed = track.elapsedSeconds(at: date), let words = lyrics.line(at: elapsed) {
            line = words
        }
        return Text(line)
            .font(.system(size: 10 * model.scale, weight: .medium))
            .foregroundStyle(.white.opacity(0.85))
            .lineLimit(1)
    }

    /// The right side of the closed Notch: a wave while the song plays, and, while the pointer is
    /// over it, previous, play/pause and next. Clicks reach it only while the pointer is over it
    /// (see PanelController), so the rest of the screen is not blocked.
    private struct SideControls: View {
        let isPlaying: Bool
        let send: (PlaybackCommand) -> Void
        let scale: CGFloat
        let hovered: Bool
        /// Height of the wave, the same as the art beside it.
        let height: CGFloat
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            ZStack(alignment: .leading) {
                if hovered {
                    HStack(spacing: 6 * scale) {
                        button("backward.fill", "Previous", .previous)
                        button(isPlaying ? "pause.fill" : "play.fill", isPlaying ? "Pause" : "Play",
                               isPlaying ? .pause : .play)
                        button("forward.fill", "Next", .next)
                    }
                    .transition(.opacity)
                } else {
                    EqualizerView(animating: !reduceMotion && isPlaying)
                        .frame(width: 16 * scale, height: height)
                        .transition(.opacity)
                        .accessibilityHidden(true)
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.15), value: hovered)
        }

        private func button(_ symbol: String, _ label: String, _ command: PlaybackCommand) -> some View {
            Button { send(command) } label: {
                Image(systemName: symbol)
                    .font(.system(size: 10 * scale, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 16 * scale, height: 16 * scale)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
        }
    }

    /// Solid black beside the Notch, so the two read as one shape, then fading to see-through.
    private var translucent: LinearGradient {
        let solid = min(0.5, model.notchSize.height / model.openSize.height)
        return LinearGradient(stops: [.init(color: .black, location: 0),
                                      .init(color: .black, location: solid),
                                      .init(color: .black.opacity(0.55), location: min(1, solid + 0.3)),
                                      .init(color: .black.opacity(0.55), location: 1)],
                              startPoint: .top, endPoint: .bottom)
    }
}
