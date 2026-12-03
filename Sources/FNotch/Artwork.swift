import AppKit
import SwiftUI

/// Album art, or a music note when there is none.
struct Artwork: View {
    let image: NSImage?
    var side: CGFloat = 96

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image).resizable().scaledToFill()
            } else {
                ZStack {
                    Color.white.opacity(0.1)
                    Image(systemName: "music.note")
                        .font(.system(size: side * 0.35))
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: side * 0.125, style: .continuous))
        .accessibilityHidden(true)
    }
}
