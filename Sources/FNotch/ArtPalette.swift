import AppKit
import CoreImage
import SwiftUI

/// Two colors from a picture: the average of its left and right halves, with the saturation
/// lifted so the backdrop shows some color even for dull art. Nil when the picture cannot be read.
enum ArtPalette {
    private static let context = CIContext(options: [.workingColorSpace: NSNull()])

    static func colors(for image: NSImage) -> [Color]? {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        let picture = CIImage(cgImage: cgImage)
        let box = picture.extent
        let halves = [CGRect(x: box.minX, y: box.minY, width: box.width / 2, height: box.height),
                      CGRect(x: box.midX, y: box.minY, width: box.width / 2, height: box.height)]
        let colors = halves.compactMap { average(of: picture, in: $0) }
        return colors.count == 2 ? colors : nil
    }

    private static func average(of picture: CIImage, in area: CGRect) -> Color? {
        guard let filter = CIFilter(name: "CIAreaAverage") else { return nil }
        filter.setValue(picture.cropped(to: area), forKey: kCIInputImageKey)
        filter.setValue(CIVector(cgRect: area), forKey: kCIInputExtentKey)
        guard let output = filter.outputImage else { return nil }
        var pixel = [UInt8](repeating: 0, count: 4)
        context.render(output, toBitmap: &pixel, rowBytes: 4,
                       bounds: CGRect(x: 0, y: 0, width: 1, height: 1), format: .RGBA8, colorSpace: nil)
        let average = NSColor(red: CGFloat(pixel[0]) / 255, green: CGFloat(pixel[1]) / 255,
                              blue: CGFloat(pixel[2]) / 255, alpha: 1)
        guard let rgb = average.usingColorSpace(.deviceRGB) else { return nil }
        var hue: CGFloat = 0, saturation: CGFloat = 0, brightness: CGFloat = 0, alpha: CGFloat = 0
        rgb.getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha)
        return Color(hue: hue, saturation: min(1, saturation * 1.4 + 0.1), brightness: max(0.35, brightness))
    }
}
