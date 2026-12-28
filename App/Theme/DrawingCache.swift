import SwiftUI

/// Keeps finished pictures of boards and pieces. Each one is drawn once for each
/// size, so the details cost nothing while pieces move.
@MainActor
final class DrawingCache {
    static let shared = DrawingCache()

    private let images = NSCache<NSString, UIImage>()

    private init() { images.countLimit = 300 }

    /// Finds a picture, or draws it. The drawing works in pixels.
    func image(
        _ name: String, _ size: CGSize, _ scale: CGFloat, draw: (CGContext, CGSize) -> Void
    ) -> UIImage {
        let pixels = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        guard pixels.width >= 1, pixels.height >= 1 else { return UIImage() }
        let key = "\(name) \(Int(pixels.width))x\(Int(pixels.height))" as NSString
        if let image = images.object(forKey: key) { return image }
        // A plain bitmap in memory. Pictures from UIGraphicsImageRenderer sometimes
        // reached the screen with blocks missing.
        guard let context = CGContext(
            data: nil, width: Int(pixels.width), height: Int(pixels.height), bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        else { return UIImage() }
        // Start at the top left, like the rest of the app.
        context.translateBy(x: 0, y: pixels.height)
        context.scaleBy(x: 1, y: -1)
        draw(context, pixels)
        guard let picture = context.makeImage() else { return UIImage() }
        let image = UIImage(cgImage: picture)
        images.setObject(image, forKey: key)
        return image
    }
}

extension CGContext {
    /// Fills a path with one color, or with an even gradient between several.
    func fill(_ path: Path, _ colors: [Color], from start: CGPoint, to end: CGPoint) {
        let colors = colors.map { UIColor($0).cgColor }
        addPath(path.cgPath)
        guard colors.count > 1,
              let gradient = CGGradient(colorsSpace: nil, colors: colors as CFArray, locations: nil) else {
            setFillColor(colors[0])
            return fillPath()
        }
        saveGState()
        clip()
        drawLinearGradient(
            gradient, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        restoreGState()
    }

    func stroke(_ path: Path, _ color: Color, _ style: StrokeStyle) {
        addPath(path.cgPath)
        setStrokeColor(UIColor(color).cgColor)
        setLineWidth(style.lineWidth)
        setLineCap(style.lineCap)
        setLineJoin(style.lineJoin)
        strokePath()
    }
}
