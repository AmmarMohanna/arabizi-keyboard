// Draw Harfi's input source badge at standard and Retina resolutions.
// Usage: swift make_icon.swift <output.tiff>
import AppKit

let output = URL(fileURLWithPath: CommandLine.arguments[1])
let size = NSSize(width: 22, height: 16)
let image = NSImage(size: size)

for scale in [1, 2] {
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(size.width) * scale, pixelsHigh: Int(size.height) * scale,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0
    ), let context = NSGraphicsContext(bitmapImageRep: rep)?.cgContext else { fatalError("Could not create bitmap") }
    rep.size = size
    context.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
    context.setFillColor(NSColor.black.cgColor)
    context.addPath(CGPath(roundedRect: CGRect(origin: .zero, size: size), cornerWidth: 5, cornerHeight: 5,
                           transform: nil))
    context.fillPath()
    // Cut out the H so the system can tint the badge and show the menu background through it.
    context.setBlendMode(.clear)
    context.fill(CGRect(x: 7, y: 3, width: 2, height: 10))
    context.fill(CGRect(x: 13, y: 3, width: 2, height: 10))
    context.fill(CGRect(x: 9, y: 7, width: 4, height: 2))
    image.addRepresentation(rep)
}
guard let tiff = image.tiffRepresentation else { fatalError("could not encode TIFF") }
try tiff.write(to: output)
