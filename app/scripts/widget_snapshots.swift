// Renders the widgets to PNGs inside the iOS Simulator, to check how they
// look without adding them to a Home Screen:
//   scripts/widget_snapshots.sh <out-dir>
import SwiftUI
import UIKit
import WidgetKit

@MainActor
func render<V: View>(_ view: V, _ size: CGSize, _ out: String, background: Bool = true) {
  let content = ZStack {
    if background {
      LinearGradient(colors: [navy, navyDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
    } else {
      Color(white: 0.15)
    }
    view.padding(background ? 16 : 6)
  }
  .frame(width: size.width, height: size.height)
  .clipShape(RoundedRectangle(cornerRadius: background ? 22 : 14, style: .continuous))
  .environment(\.colorScheme, .dark)
  let r = ImageRenderer(content: content)
  r.scale = 3
  if let data = r.uiImage?.pngData() {
    try? data.write(to: URL(fileURLWithPath: out))
    print("wrote", out)
  }
}

@main
struct Snapshots {
  static func main() async {
    let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "/tmp"
    let e = ComingUpEntry(date: .now, summary: .sample)
    let none = ComingUpEntry(date: .now, summary: WidgetSummary(dues: [], ready: 7, readyTotal: 7))
    await MainActor.run {
      render(ComingUpView(entry: e, forcedFamily: .systemSmall), CGSize(width: 170, height: 170), "\(out)/widget-small.png")
      render(ComingUpView(entry: e, forcedFamily: .systemMedium), CGSize(width: 364, height: 170), "\(out)/widget-medium.png")
      render(ComingUpView(entry: none, forcedFamily: .systemSmall), CGSize(width: 170, height: 170), "\(out)/widget-small-clear.png")
      render(ComingUpAccessoryView(entry: e, forcedFamily: .accessoryRectangular), CGSize(width: 172, height: 76), "\(out)/lock-rect.png", background: false)
      render(ComingUpAccessoryView(entry: e, forcedFamily: .accessoryCircular), CGSize(width: 76, height: 76), "\(out)/lock-circle.png", background: false)
    }
  }
}
