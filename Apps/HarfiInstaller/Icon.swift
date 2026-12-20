// Draw the Harfi key at each size instead of scaling up the menu bitmap.
import AppKit

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let n = size * scale
        let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8,
                                     samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                     bytesPerRow: 0, bitsPerPixel: 0)!
        let context = NSGraphicsContext(bitmapImageRep: image)!.cgContext
        context.scaleBy(x: CGFloat(n) / 1024, y: CGFloat(n) / 1024)
        let key = CGPath(roundedRect: CGRect(x: 96, y: 96, width: 832, height: 832),
                         cornerWidth: 188, cornerHeight: 188, transform: nil)
        context.saveGState()
        context.setShadow(offset: CGSize(width: 0, height: -14), blur: 32, color: NSColor.black.withAlphaComponent(0.3).cgColor)
        context.addPath(key)
        context.fillPath()
        context.restoreGState()
        context.addPath(key)
        context.clip()
        let colors = [NSColor(white: 0.22, alpha: 1).cgColor, NSColor(white: 0.045, alpha: 1).cgColor] as CFArray
        context.drawLinearGradient(CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: nil)!,
                                   start: CGPoint(x: 512, y: 928), end: CGPoint(x: 512, y: 96), options: [])
        context.setFillColor(NSColor.white.cgColor)
        for rect in [CGRect(x: 310, y: 274, width: 104, height: 476),
                     CGRect(x: 610, y: 274, width: 104, height: 476),
                     CGRect(x: 406, y: 470, width: 212, height: 86)] {
            context.addPath(CGPath(roundedRect: rect, cornerWidth: 10, cornerHeight: 10, transform: nil))
            context.fillPath()
        }
        let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
        try image.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(name))
    }
}
