// Store images: real simulator captures (scripts/screenshot_tour.sh with --dart-define=STORE=true) on the Twofold
// navy background with a headline.
//   swift scripts/store_screenshots.swift <iphone-captures> <ipad-captures> <widget-renders> <icon-1024.png> <out-dir>
// Writes app-store/iphone-69-N_*.jpg (1320×2868), app-store/ipad-13-N_*.jpg (2064×2752),
// play-store/phone-N_*.png (1080×1920), play-store/feature-graphic-1024x500.png, play-store/icon-512.png and
// app-store/icon-1024.png. App Store Connect rejects screenshots with transparency, hence JPEG there.
import AppKit

let args = CommandLine.arguments
guard args.count >= 6 else {
  print("usage: store_screenshots.swift <iphone> <ipad> <widgets> <icon-1024> <out>")
  exit(1)
}
let (iphoneDir, ipadDir, widgetDir, iconPath, outDir) = (args[1], args[2], args[3], args[4], args[5])

// Order = store order: [capture, slug, headline, subline]
let shots: [(String, String, String, String)] = [
  ("05_vault", "vault", "Everything your family\nwould need", "Policies, accounts, passwords and who to call, in one calm place."),
  ("08_item_detail", "policy", "Ready on a bad day", "Policy numbers, helplines and what to do, a tap away."),
  ("13_family", "family", "Shared only with\nyour family", "Pair phones in person. They sync on your home Wi-Fi. No servers."),
  ("widgets", "renewals", "Never miss\na renewal", "Reminders and widgets that never show private details."),
  ("10_login_detail", "passwords", "Passwords,\nsafely shared", "Copy in a tap. The clipboard clears itself in 30 seconds."),
  ("03_recovery_kit", "recovery", "A key for\nthe worst day", "Print a recovery kit and keep it with your papers."),
  ("14_settings", "private", "Private by design", "Encrypted on your phones. No accounts, no ads, nothing collected."),
]

let navy = NSColor(srgbRed: 0.13, green: 0.25, blue: 0.43, alpha: 1)
let navyDeep = NSColor(srgbRed: 0.03, green: 0.07, blue: 0.13, alpha: 1)
let gold = NSColor(srgbRed: 0.95, green: 0.77, blue: 0.36, alpha: 1)

func load(_ path: String) -> NSImage? { NSImage(contentsOfFile: path) }

func canvas(_ w: Int, _ h: Int, _ draw: (CGRect) -> Void) -> NSBitmapImageRep {
  let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8, samplesPerPixel: 4,
    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  rep.size = NSSize(width: w, height: h)
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  let rect = CGRect(x: 0, y: 0, width: w, height: h)
  navyDeep.setFill()
  rect.fill()
  NSGradient(colors: [navy, navyDeep])!.draw(
    fromCenter: NSPoint(x: rect.midX, y: rect.maxY), radius: 0,
    toCenter: NSPoint(x: rect.midX, y: rect.maxY), radius: CGFloat(h) * 1.05, options: [])
  draw(rect)
  NSGraphicsContext.restoreGraphicsState()
  return rep
}

func text(_ s: String, size: CGFloat, weight: NSFont.Weight, color: NSColor, in rect: CGRect) -> CGFloat {
  let p = NSMutableParagraphStyle()
  p.alignment = .center
  p.lineSpacing = size * 0.04
  let attrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color, .paragraphStyle: p,
    .kern: weight == .bold ? -size * 0.012 : 0,
  ]
  let str = NSAttributedString(string: s, attributes: attrs)
  let bound = str.boundingRect(with: NSSize(width: rect.width, height: 10_000), options: [.usesLineFragmentOrigin])
  str.draw(with: CGRect(x: rect.minX, y: rect.maxY - bound.height, width: rect.width, height: bound.height),
           options: [.usesLineFragmentOrigin])
  return bound.height
}

/// A capture in a thin dark bezel with rounded corners, top-aligned at `top`.
func device(_ img: NSImage, centerX: CGFloat, top: CGFloat, width: CGFloat, tablet: Bool) {
  let h = width * img.size.height / img.size.width
  let frame = CGRect(x: centerX - width / 2, y: top - h, width: width, height: h)
  let bezel = width * 0.022
  let outer = frame.insetBy(dx: -bezel, dy: -bezel)
  let r = width * (tablet ? 0.03 : 0.105)
  NSGraphicsContext.saveGraphicsState()
  let shadow = NSShadow()
  shadow.shadowColor = NSColor.black.withAlphaComponent(0.55)
  shadow.shadowBlurRadius = width * 0.06
  shadow.shadowOffset = NSSize(width: 0, height: -width * 0.02)
  shadow.set()
  NSColor(white: 0.08, alpha: 1).setFill()
  NSBezierPath(roundedRect: outer, xRadius: r + bezel, yRadius: r + bezel).fill()
  NSGraphicsContext.restoreGraphicsState()
  NSColor(white: 1, alpha: 0.14).setStroke()
  let rim = NSBezierPath(roundedRect: outer.insetBy(dx: 1, dy: 1), xRadius: r + bezel, yRadius: r + bezel)
  rim.lineWidth = 2
  rim.stroke()
  NSGraphicsContext.saveGraphicsState()
  NSBezierPath(roundedRect: frame, xRadius: r, yRadius: r).addClip()
  img.draw(in: frame)
  NSGraphicsContext.restoreGraphicsState()
}

/// Widgets arranged as they'd sit on a Home Screen and Lock Screen.
func widgets(centerX: CGFloat, top: CGFloat, width: CGFloat) {
  guard let medium = load("\(widgetDir)/widget-medium.png"), let small = load("\(widgetDir)/widget-small.png"),
    let clear = load("\(widgetDir)/widget-small-clear.png"), let rect = load("\(widgetDir)/lock-rect.png"),
    let circle = load("\(widgetDir)/lock-circle.png")
  else { return }
  func put(_ img: NSImage, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat) -> CGFloat {
    let h = w * img.size.height / img.size.width
    NSGraphicsContext.saveGraphicsState()
    let s = NSShadow()
    s.shadowColor = NSColor.black.withAlphaComponent(0.5)
    s.shadowBlurRadius = w * 0.06
    s.shadowOffset = NSSize(width: 0, height: -w * 0.02)
    s.set()
    img.draw(in: CGRect(x: x, y: y - h, width: w, height: h))
    NSGraphicsContext.restoreGraphicsState()
    return h
  }
  let gap = width * 0.05
  let left = centerX - width / 2
  var y = top
  y -= put(medium, left, y, width) + gap
  let half = (width - gap) / 2
  let sh = put(small, left, y, half)
  _ = put(clear, left + half + gap, y, half)
  y -= sh + gap * 1.6
  let rw = width * 0.62
  let rh = put(rect, left, y, rw)
  _ = put(circle, left + rw + gap, y, rh)
}

func save(_ rep: NSBitmapImageRep, _ path: String, jpeg: Bool) {
  let data = jpeg
    ? rep.representation(using: .jpeg, properties: [.compressionFactor: 0.92])!
    : rep.representation(using: .png, properties: [:])!
  try! data.write(to: URL(fileURLWithPath: path))
  print("wrote", path)
}

func slide(w: Int, h: Int, dir: String, shot: (String, String, String, String), tablet: Bool) -> NSBitmapImageRep {
  canvas(w, h) { rect in
    let W = CGFloat(w), H = CGFloat(h)
    let pad = W * 0.07
    let titleSize = W * (tablet ? 0.058 : 0.082)
    var top = H - H * (tablet ? 0.055 : 0.065)
    top -= text(shot.2, size: titleSize, weight: .bold, color: .white,
                in: CGRect(x: pad, y: 0, width: W - 2 * pad, height: top))
    top -= titleSize * 0.35
    top -= text(shot.3, size: titleSize * 0.42, weight: .medium, color: NSColor.white.withAlphaComponent(0.72),
                in: CGRect(x: pad * 1.3, y: 0, width: W - 2.6 * pad, height: top))
    top -= H * (tablet ? 0.04 : 0.045)
    if shot.0 == "widgets" {
      widgets(centerX: rect.midX, top: top - H * 0.02, width: W * (tablet ? 0.6 : 0.82))
    } else if let img = load("\(dir)/\(shot.0).png") {
      device(img, centerX: rect.midX, top: top, width: W * 0.8, tablet: tablet && w > 1500)
    }
  }
}

let fm = FileManager.default
let appStore = "\(outDir)/app-store", play = "\(outDir)/play-store"
try? fm.createDirectory(atPath: appStore, withIntermediateDirectories: true)
try? fm.createDirectory(atPath: play, withIntermediateDirectories: true)

for (i, s) in shots.enumerated() {
  save(slide(w: 1320, h: 2868, dir: iphoneDir, shot: s, tablet: false),
       "\(appStore)/iphone-69-\(i + 1)_\(s.1).jpg", jpeg: true)
  save(slide(w: 2064, h: 2752, dir: ipadDir, shot: s, tablet: true),
       "\(appStore)/ipad-13-\(i + 1)_\(s.1).jpg", jpeg: true)
  if i < 6 {
    save(slide(w: 1080, h: 1920, dir: iphoneDir, shot: s, tablet: true),
         "\(play)/phone-\(i + 1)_\(s.1).png", jpeg: false)
  }
}

// Icons and the Play feature graphic.
if let icon = load(iconPath) {
  func iconRep(_ px: Int) -> NSBitmapImageRep {
    canvas(px, px) { r in icon.draw(in: r) }
  }
  save(iconRep(1024), "\(appStore)/icon-1024.png", jpeg: false)
  save(iconRep(512), "\(play)/icon-512.png", jpeg: false)
  let fg = canvas(1024, 500) { rect in
    let s: CGFloat = 250
    let iconRect = CGRect(x: 90, y: (rect.height - s) / 2, width: s, height: s)
    NSGraphicsContext.saveGraphicsState()
    NSBezierPath(roundedRect: iconRect, xRadius: s * 0.225, yRadius: s * 0.225).addClip()
    icon.draw(in: iconRect)
    NSGraphicsContext.restoreGraphicsState()
    let x: CGFloat = 390
    _ = text("Twofold", size: 92, weight: .bold, color: .white,
             in: CGRect(x: x, y: 0, width: 580, height: 330))
    _ = text("Your family's papers, encrypted\nand shared only by you", size: 34, weight: .medium,
             color: gold, in: CGRect(x: x, y: 0, width: 580, height: 222))
  }
  save(fg, "\(play)/feature-graphic-1024x500.png", jpeg: false)
}
