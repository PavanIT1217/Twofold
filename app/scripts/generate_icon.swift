// Draws the Twofold app icon (light, dark and tinted) at 1024 px.
//   swift scripts/generate_icon.swift <out-dir>
// Two folded sheets, one behind the other: the family vault shared by two.
import AppKit
import CoreGraphics

enum Variant { case light, dark, tinted, launch }

func color(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
  CGColor(
    srgbRed: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255,
    blue: CGFloat(hex & 0xff) / 255, alpha: a)
}

func gradient(_ c: [CGColor]) -> CGGradient {
  CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: c as CFArray, locations: nil)!
}

/// A sheet with a folded top-right corner, centred on the origin.
func sheetPath(w: CGFloat, h: CGFloat, r: CGFloat, fold: CGFloat) -> CGPath {
  let p = CGMutablePath()
  let x0 = -w / 2, y0 = -h / 2, x1 = w / 2, y1 = h / 2
  // Flipped coordinates (y down). Start top-left.
  p.move(to: CGPoint(x: x0 + r, y: y0))
  p.addLine(to: CGPoint(x: x1 - fold, y: y0))
  p.addLine(to: CGPoint(x: x1, y: y0 + fold))
  p.addLine(to: CGPoint(x: x1, y: y1 - r))
  p.addQuadCurve(to: CGPoint(x: x1 - r, y: y1), control: CGPoint(x: x1, y: y1))
  p.addLine(to: CGPoint(x: x0 + r, y: y1))
  p.addQuadCurve(to: CGPoint(x: x0, y: y1 - r), control: CGPoint(x: x0, y: y1))
  p.addLine(to: CGPoint(x: x0, y: y0 + r))
  p.addQuadCurve(to: CGPoint(x: x0 + r, y: y0), control: CGPoint(x: x0, y: y0))
  p.closeSubpath()
  return p
}

func draw(_ v: Variant, size: Int, to url: URL) {
  let s = CGFloat(size)
  let ctx = CGContext(
    data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpace(name: CGColorSpace.sRGB)!,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  // y down, like the rest of our drawing code.
  ctx.translateBy(x: 0, y: s)
  ctx.scaleBy(x: s / 1024, y: -s / 1024)

  switch v {
  case .light:
    ctx.drawLinearGradient(
      gradient([color(0x2B4C7A), color(0x0F1F38)]), start: .zero,
      end: CGPoint(x: 1024, y: 1024), options: [])
  case .dark:
    ctx.drawLinearGradient(
      gradient([color(0x1C2230), color(0x05070B)]), start: .zero,
      end: CGPoint(x: 0, y: 1024), options: [])
  case .tinted:
    ctx.setFillColor(color(0x000000))
    ctx.fill(CGRect(x: 0, y: 0, width: 1024, height: 1024))
  case .launch:
    break  // Transparent: the launch screen supplies the navy.
  }

  let w: CGFloat = 430, h: CGFloat = 540, r: CGFloat = 46, fold: CGFloat = 128

  // Back sheet: gold, tilted left.
  ctx.saveGState()
  ctx.translateBy(x: 440, y: 520)
  ctx.rotate(by: -0.17)
  let back = sheetPath(w: w, h: h, r: r, fold: fold)
  ctx.addPath(back)
  ctx.clip()
  switch v {
  case .light, .dark, .launch:
    ctx.drawLinearGradient(
      gradient([color(0xF6D27A), color(0xC98A1E)]), start: CGPoint(x: -w / 2, y: -h / 2),
      end: CGPoint(x: w / 2, y: h / 2), options: [])
  case .tinted:
    ctx.setFillColor(color(0x9A9A9A))
    ctx.fill(CGRect(x: -w, y: -h, width: 2 * w, height: 2 * h))
  }
  ctx.restoreGState()

  // Front sheet: cream, tilted right, with a soft shadow.
  ctx.saveGState()
  ctx.translateBy(x: 590, y: 545)
  ctx.rotate(by: 0.09)
  let front = sheetPath(w: w, h: h, r: r, fold: fold)
  ctx.setShadow(offset: CGSize(width: -10, height: 22), blur: 46, color: color(0x000000, 0.38))
  ctx.addPath(front)
  ctx.setFillColor(v == .tinted ? color(0xFFFFFF) : color(0xFBF6EC))
  ctx.fillPath()
  ctx.setShadow(offset: .zero, blur: 0, color: nil)
  if v != .tinted {
    ctx.addPath(front)
    ctx.clip()
    ctx.drawLinearGradient(
      gradient([color(0xFFFDF8), color(0xEDE3CF)]), start: CGPoint(x: -w / 2, y: -h / 2),
      end: CGPoint(x: w / 2, y: h / 2), options: [])
    ctx.resetClip()
  }
  // Dog-ear.
  let ear = CGMutablePath()
  ear.move(to: CGPoint(x: w / 2 - fold, y: -h / 2))
  ear.addLine(to: CGPoint(x: w / 2 - fold, y: -h / 2 + fold - 26))
  ear.addQuadCurve(
    to: CGPoint(x: w / 2 - fold + 26, y: -h / 2 + fold),
    control: CGPoint(x: w / 2 - fold, y: -h / 2 + fold))
  ear.addLine(to: CGPoint(x: w / 2, y: -h / 2 + fold))
  ear.closeSubpath()
  ctx.addPath(ear)
  ctx.setFillColor(v == .tinted ? color(0xBDBDBD) : color(0xE0A93A))
  ctx.fillPath()
  // Keyhole.
  let ink = v == .tinted ? color(0x3A3A3A) : color(0x1B355A)
  ctx.setFillColor(ink)
  ctx.fillEllipse(in: CGRect(x: -52, y: 10, width: 104, height: 104))
  let stem = CGMutablePath()
  stem.move(to: CGPoint(x: -26, y: 90))
  stem.addLine(to: CGPoint(x: 26, y: 90))
  stem.addLine(to: CGPoint(x: 44, y: 200))
  stem.addLine(to: CGPoint(x: -44, y: 200))
  stem.closeSubpath()
  ctx.addPath(stem)
  ctx.fillPath()
  ctx.restoreGState()

  let image = ctx.makeImage()!
  let rep = NSBitmapImageRep(cgImage: image)
  try! rep.representation(using: .png, properties: [:])!.write(to: url)
  print("wrote", url.path)
}

let out = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".")
try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
draw(.light, size: 1024, to: out.appendingPathComponent("icon-1024.png"))
draw(.dark, size: 1024, to: out.appendingPathComponent("icon-dark-1024.png"))
draw(.tinted, size: 1024, to: out.appendingPathComponent("icon-tinted-1024.png"))
for (scale, px) in [(1, 168), (2, 336), (3, 504)] {
  draw(.launch, size: px, to: out.appendingPathComponent("launch@\(scale)x.png"))
}
