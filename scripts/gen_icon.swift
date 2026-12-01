import AppKit

// Generates SafeCheck's app icon — an original iPhone silhouette with a
// green safety checkmark. No stock imagery, no licensing. 1024x1024.

let size = NSSize(width: 1024, height: 1024)
let image = NSImage(size: size)
image.lockFocus()

guard let ctx = NSGraphicsContext.current?.cgContext else { exit(1) }
ctx.translateBy(x: 0, y: size.height)
ctx.scaleBy(x: 1, y: -1)   // flip for CG coordinate space

let full = CGRect(x: 0, y: 0, width: size.width, height: size.height)

// ---- Background: vertical dark gradient ----
let bgColors = [
    NSColor(calibratedRed: 0.10, green: 0.12, blue: 0.16, alpha: 1).cgColor,
    NSColor(calibratedRed: 0.05, green: 0.06, blue: 0.09, alpha: 1).cgColor,
]
let bgGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                        colors: bgColors as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(bgGrad, start: CGPoint(x: 0, y: 1024),
                       end: CGPoint(x: 0, y: 0), options: [])

// ---- Outer glow ring (subtle green) ----
ctx.setStrokeColor(NSColor(calibratedRed: 0.15, green: 0.75, blue: 0.45, alpha: 0.25).cgColor)
ctx.setLineWidth(14)
ctx.strokeEllipse(in: full.insetBy(dx: 30, dy: 30))

// ---- iPhone body ----
let body = CGRect(x: 262, y: 148, width: 500, height: 728)
let bodyPath = CGPath(roundedRect: body, cornerWidth: 96, cornerHeight: 96, transform: nil)
ctx.addPath(bodyPath)
ctx.setFillColor(NSColor(calibratedRed: 0.16, green: 0.18, blue: 0.22, alpha: 1).cgColor)
ctx.fillPath()

// metal side highlight (left edge)
let sidePath = CGPath(roundedRect: body.insetBy(dx: 6, dy: 6),
                      cornerWidth: 90, cornerHeight: 90, transform: nil)
ctx.addPath(sidePath)
ctx.setStrokeColor(NSColor(calibratedRed: 0.55, green: 0.62, blue: 0.70, alpha: 0.9).cgColor)
ctx.setLineWidth(8)
ctx.strokePath()

// ---- Screen (slightly inset, green-tinted) ----
let screen = CGRect(x: 286, y: 182, width: 452, height: 650)
let screenPath = CGPath(roundedRect: screen, cornerWidth: 40, cornerHeight: 40, transform: nil)
ctx.addPath(screenPath)
ctx.setFillColor(NSColor(calibratedRed: 0.08, green: 0.11, blue: 0.13, alpha: 1).cgColor)
ctx.fillPath()

// screen subtle green top-tint
let tintColors = [
    NSColor(calibratedRed: 0.10, green: 0.30, blue: 0.20, alpha: 0.35).cgColor,
    NSColor(calibratedRed: 0.08, green: 0.11, blue: 0.13, alpha: 0).cgColor,
]
let tintGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                          colors: tintColors as CFArray, locations: [0, 1])!
ctx.saveGState()
ctx.addPath(screenPath)
ctx.clip()
ctx.drawLinearGradient(tintGrad, start: CGPoint(x: 512, y: 832),
                       end: CGPoint(x: 512, y: 182), options: [])
ctx.restoreGState()

// dynamic island (notch)
let island = CGRect(x: 458, y: 804, width: 108, height: 26)
ctx.addPath(CGPath(roundedRect: island, cornerWidth: 13, cornerHeight: 13, transform: nil))
ctx.setFillColor(NSColor(calibratedRed: 0.02, green: 0.03, blue: 0.05, alpha: 1).cgColor)
ctx.fillPath()

// ---- Checkmark (green) ----
ctx.setStrokeColor(NSColor(calibratedRed: 0.20, green: 0.85, blue: 0.55, alpha: 1).cgColor)
ctx.setLineWidth(64)
ctx.setLineCap(.round)
ctx.setLineJoin(.round)
let check = CGMutablePath()
check.move(to: CGPoint(x: 402, y: 470))
check.addLine(to: CGPoint(x: 484, y: 552))
check.addLine(to: CGPoint(x: 642, y: 382))
ctx.addPath(check)
ctx.strokePath()

image.unlockFocus()
ctx.flush()

guard let tiffData = image.tiffRepresentation,
      let rep = NSBitmapImageRep(data: tiffData),
      let png = rep.representation(using: .png, properties: [:]) else { exit(1) }
try! png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
print("wrote", CommandLine.arguments[1], "\(png.count) bytes")
