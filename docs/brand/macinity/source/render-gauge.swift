// Gauge M identity (3.3.0). Usage: swift render-gauge.swift <out-dir>
// Writes: AppIcon-1024.png, Macinity.iconset/*, MacinityLogo.png, MacinityMenuTemplate(.png|@2x.png), app-icon.svg
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let out = CommandLine.arguments[1]
try? FileManager.default.createDirectory(atPath: out + "/Macinity.iconset", withIntermediateDirectories: true)
let space = CGColorSpace(name: CGColorSpace.sRGB)!
func c(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
  CGColor(colorSpace: space, components: [CGFloat((hex >> 16) & 255) / 255, CGFloat((hex >> 8) & 255) / 255, CGFloat(hex & 255) / 255, a])!
}
func grad(_ cols: [CGColor]) -> CGGradient {
  CGGradient(colorsSpace: space, colors: cols as CFArray, locations: nil)!
}
func save(_ ctx: CGContext, _ path: String) throws {
  let image = ctx.makeImage()!
  let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil)!
  CGImageDestinationAddImage(dest, image, nil)
  guard CGImageDestinationFinalize(dest) else { throw NSError(domain: "render", code: 1) }
}
func context(_ px: Int) -> CGContext {
  let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: px * 4, space: space,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.translateBy(x: 0, y: CGFloat(px)); ctx.scaleBy(x: 1, y: -1) // top-left origin
  ctx.interpolationQuality = .high
  return ctx
}

enum Style { case color(mColor: CGColor, track: CGColor), template }

// Draws the gauge in a 512-unit space centred at (256,256).
func gauge(_ ctx: CGContext, _ style: Style, ringWidth: CGFloat = 34, mWidth: CGFloat = 26) {
  let center = CGPoint(x: 256, y: 256), r: CGFloat = 150
  let start = -CGFloat.pi / 2, end = start + 256 * .pi / 180
  var track = c(0x2B3448), m = c(0xFFFFFF)
  switch style {
  case .color(let mc, let tc): m = mc; track = tc
  case .template: track = c(0x000000, 0.3); m = c(0x000000)
  }
  ctx.saveGState()
  ctx.setLineCap(.round); ctx.setLineJoin(.round)
  ctx.setStrokeColor(track); ctx.setLineWidth(ringWidth)
  ctx.addArc(center: center, radius: r, startAngle: 0, endAngle: .pi * 2, clockwise: false); ctx.strokePath()
  // value arc
  ctx.saveGState()
  ctx.addArc(center: center, radius: r, startAngle: start, endAngle: end, clockwise: false)
  ctx.setLineWidth(ringWidth)
  ctx.replacePathWithStrokedPath(); ctx.clip()
  switch style {
  case .template: ctx.setFillColor(c(0x000000)); ctx.fill(CGRect(x: 0, y: 0, width: 512, height: 512))
  case .color:
    ctx.drawLinearGradient(grad([c(0x5EE6C8), c(0x3B82F6)]), start: CGPoint(x: 150, y: 100), end: CGPoint(x: 400, y: 410), options: [])
  }
  ctx.restoreGState()
  // M
  ctx.setStrokeColor(m); ctx.setLineWidth(mWidth)
  ctx.move(to: CGPoint(x: 200, y: 322)); ctx.addLine(to: CGPoint(x: 200, y: 200))
  ctx.addLine(to: CGPoint(x: 256, y: 262)); ctx.addLine(to: CGPoint(x: 312, y: 200)); ctx.addLine(to: CGPoint(x: 312, y: 322))
  ctx.strokePath()
  ctx.restoreGState()
}

func appIcon(_ px: Int) -> CGContext {
  let ctx = context(px)
  ctx.scaleBy(x: CGFloat(px) / 512, y: CGFloat(px) / 512)
  let tile = CGPath(roundedRect: CGRect(x: 24, y: 24, width: 464, height: 464), cornerWidth: 104, cornerHeight: 104, transform: nil)
  ctx.saveGState(); ctx.addPath(tile); ctx.clip()
  ctx.drawLinearGradient(grad([c(0x1D2433), c(0x0A0D14)]), start: CGPoint(x: 0, y: 24), end: CGPoint(x: 0, y: 488), options: [])
  ctx.restoreGState()
  ctx.addPath(tile); ctx.setStrokeColor(c(0x607084, 0.35)); ctx.setLineWidth(2); ctx.strokePath()
  gauge(ctx, .color(mColor: c(0xFFFFFF), track: c(0x2B3448)))
  return ctx
}
// Cropped mark (no tile): ring spans 350 units -> fills the canvas.
func mark(_ px: Int, _ style: Style, ringWidth: CGFloat = 34, mWidth: CGFloat = 26) -> CGContext {
  let ctx = context(px)
  let s = CGFloat(px) / 350
  ctx.scaleBy(x: s, y: s); ctx.translateBy(x: -81, y: -81)
  gauge(ctx, style, ringWidth: ringWidth, mWidth: mWidth)
  return ctx
}

try save(appIcon(1024), out + "/AppIcon-1024.png")
for (name, px) in [("16x16", 16), ("16x16@2x", 32), ("32x32", 32), ("32x32@2x", 64), ("128x128", 128), ("128x128@2x", 256),
                   ("256x256", 256), ("256x256@2x", 512), ("512x512", 512), ("512x512@2x", 1024)] {
  try save(appIcon(px), out + "/Macinity.iconset/icon_\(name).png")
}
try save(mark(1024, .color(mColor: c(0x4169F5), track: c(0x8A93A8, 0.35))), out + "/MacinityLogo.png")
// Heavier strokes keep the glyph legible at 18 pt.
try save(mark(18, .template, ringWidth: 44, mWidth: 40), out + "/MacinityMenuTemplate.png")
try save(mark(36, .template, ringWidth: 44, mWidth: 40), out + "/MacinityMenuTemplate@2x.png")
print("ok")
