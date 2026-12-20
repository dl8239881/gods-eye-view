import AppKit
import Foundation

let size: CGFloat = 1024
let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()

guard let ctx = NSGraphicsContext.current?.cgContext else {
    fputs("No graphics context\n", stderr)
    exit(1)
}

let rect = CGRect(x: 0, y: 0, width: size, height: size)
ctx.setFillColor(NSColor(calibratedRed: 0.149, green: 0.561, blue: 0.227, alpha: 1).cgColor)
ctx.fill(rect)

let inner = rect.insetBy(dx: 70, dy: 70)
ctx.setStrokeColor(NSColor(calibratedRed: 0.059, green: 0.388, blue: 0.169, alpha: 0.35).cgColor)
ctx.setLineWidth(18)
ctx.stroke(inner)

func drawE(origin: CGPoint, scale: CGFloat) {
    let path = CGMutablePath()
    let w = 250 * scale
    let h = 340 * scale
    let t = 58 * scale
    path.addRect(CGRect(x: origin.x, y: origin.y, width: t, height: h))
    path.addRect(CGRect(x: origin.x, y: origin.y + h - t, width: w, height: t))
    path.addRect(CGRect(x: origin.x, y: origin.y + (h - t) / 2, width: w * 0.78, height: t))
    path.addRect(CGRect(x: origin.x, y: origin.y, width: w, height: t))
    ctx.addPath(path)
    ctx.setFillColor(NSColor.white.cgColor)
    ctx.fillPath()
}

drawE(origin: CGPoint(x: 230, y: 342), scale: 1)
drawE(origin: CGPoint(x: 530, y: 342), scale: 1)

image.unlockFocus()

guard
    let tiff = image.tiffRepresentation,
    let rep = NSBitmapImageRep(data: tiff),
    let png = rep.representation(using: .png, properties: [:])
else {
    fputs("Failed to encode PNG\n", stderr)
    exit(1)
}

let out = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "Fleeca/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
try png.write(to: URL(fileURLWithPath: out))
print("Wrote \(out)")
