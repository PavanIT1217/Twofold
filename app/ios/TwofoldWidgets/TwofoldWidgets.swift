import AppIntents
import SwiftUI
import WidgetKit

// MARK: - Timeline

struct ComingUpEntry: TimelineEntry {
  let date: Date
  let summary: WidgetSummary?
}

struct ComingUpProvider: TimelineProvider {
  func placeholder(in context: Context) -> ComingUpEntry {
    ComingUpEntry(date: .now, summary: .sample)
  }

  func getSnapshot(in context: Context, completion: @escaping (ComingUpEntry) -> Void) {
    completion(
      ComingUpEntry(
        date: .now, summary: context.isPreview ? .sample : (WidgetSummary.load() ?? .sample)))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<ComingUpEntry>) -> Void) {
    // One entry per day so "in N days" stays right without the app running.
    let summary = WidgetSummary.load()
    let today = Calendar.current.startOfDay(for: .now)
    let entries = (0..<7).map { offset -> ComingUpEntry in
      let day = Calendar.current.date(byAdding: .day, value: offset, to: today)!
      return ComingUpEntry(date: offset == 0 ? .now : day, summary: summary)
    }
    completion(Timeline(entries: entries, policy: .atEnd))
  }
}

// MARK: - Shared pieces

let navy = Color(red: 0.13, green: 0.25, blue: 0.42)
let navyDeep = Color(red: 0.07, green: 0.14, blue: 0.25)
private let gold = Color(red: 0.95, green: 0.77, blue: 0.36)

private func whenText(_ days: Int) -> String {
  switch days {
  case 0: return "Today"
  case 1: return "Tomorrow"
  default: return "In \(days) days"
  }
}

private struct Header: View {
  var body: some View {
    HStack(spacing: 5) {
      Image(systemName: "lock.shield.fill")
        .font(.system(size: 12, weight: .semibold))
        .foregroundStyle(gold)
      Text("Twofold")
        .font(.system(size: 13, weight: .semibold))
        .foregroundStyle(.white.opacity(0.85))
    }
  }
}

private struct ReadinessRing: View {
  let ready: Int
  let total: Int
  var size: CGFloat = 54

  var body: some View {
    let fraction = total == 0 ? 1 : Double(ready) / Double(total)
    ZStack {
      Circle().stroke(.white.opacity(0.18), lineWidth: 6)
      Circle()
        .trim(from: 0, to: fraction)
        .stroke(
          ready >= total ? Color.green : gold,
          style: StrokeStyle(lineWidth: 6, lineCap: .round)
        )
        .rotationEffect(.degrees(-90))
      Text("\(ready)/\(total)")
        .font(.system(size: size * 0.26, weight: .bold, design: .rounded))
        .foregroundStyle(.white)
    }
    .frame(width: size, height: size)
  }
}

// MARK: - Home Screen

struct ComingUpView: View {
  @Environment(\.widgetFamily) private var environmentFamily
  let entry: ComingUpEntry
  /// Lets the snapshot script render each size outside WidgetKit.
  var forcedFamily: WidgetFamily? = nil
  private var family: WidgetFamily { forcedFamily ?? environmentFamily }

  var body: some View {
    let summary = entry.summary
    let upcoming = summary?.upcoming(from: entry.date) ?? []
    let next = upcoming.first
    let days = next.map { summary!.daysUntil($0, from: entry.date) }
    let soon = upcoming.filter { summary!.daysUntil($0, from: entry.date) <= 30 }.count

    let nextBlock = VStack(alignment: .leading, spacing: 2) {
      if let days {
        Text("Next renewal")
          .font(.system(size: 13, weight: .medium))
          .foregroundStyle(.white.opacity(0.75))
        Text(whenText(days))
          .font(.system(size: 24, weight: .bold, design: .rounded))
          .foregroundStyle(days <= 7 ? gold : .white)
          .minimumScaleFactor(0.7)
          .lineLimit(1)
        Text(soon == 1 ? "1 due this month" : "\(soon) due this month")
          .font(.system(size: 12, weight: .medium))
          .foregroundStyle(.white.opacity(0.7))
      } else if summary == nil {
        Text("Open Twofold")
          .font(.system(size: 17, weight: .bold, design: .rounded))
          .foregroundStyle(.white)
        Text("to see renewals here")
          .font(.system(size: 12, weight: .medium))
          .foregroundStyle(.white.opacity(0.7))
      } else {
        Image(systemName: "checkmark.circle.fill")
          .font(.system(size: 22))
          .foregroundStyle(.green)
        Text("Nothing due")
          .font(.system(size: 17, weight: .bold, design: .rounded))
          .foregroundStyle(.white)
        Text("in the next 45 days")
          .font(.system(size: 12, weight: .medium))
          .foregroundStyle(.white.opacity(0.7))
      }
    }

    Button(intent: OpenComingUpIntent()) {
      Group {
        if family == .systemMedium {
          HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
              Header()
              Spacer(minLength: 0)
              nextBlock
            }
            Spacer(minLength: 0)
            if let summary {
              VStack(spacing: 6) {
                ReadinessRing(ready: summary.ready, total: summary.readyTotal, size: 70)
                Text("Family readiness")
                  .font(.system(size: 11, weight: .medium))
                  .foregroundStyle(.white.opacity(0.7))
              }
            }
          }
        } else {
          VStack(alignment: .leading, spacing: 8) {
            Header()
            Spacer(minLength: 0)
            nextBlock
          }
          .frame(maxWidth: .infinity, alignment: .leading)
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
    .buttonStyle(.plain)
    .containerBackground(for: .widget) {
      LinearGradient(
        colors: [navy, navyDeep], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
  }
}

// MARK: - Lock Screen

struct ComingUpAccessoryView: View {
  @Environment(\.widgetFamily) private var environmentFamily
  let entry: ComingUpEntry
  var forcedFamily: WidgetFamily? = nil
  private var family: WidgetFamily { forcedFamily ?? environmentFamily }

  var body: some View {
    let summary = entry.summary
    let next = summary?.upcoming(from: entry.date).first
    let days = next.map { summary!.daysUntil($0, from: entry.date) }

    Group {
      switch family {
      case .accessoryCircular:
        if let days {
          VStack(spacing: 0) {
            Image(systemName: "calendar")
              .font(.system(size: 11, weight: .semibold))
            Text(days == 0 ? "Now" : "\(days)d")
              .font(.system(size: 18, weight: .bold, design: .rounded))
          }
        } else if let summary {
          Gauge(value: Double(summary.ready), in: 0...Double(max(summary.readyTotal, 1))) {
            Image(systemName: "lock.shield.fill")
          } currentValueLabel: {
            Text("\(summary.ready)")
          }
          .gaugeStyle(.accessoryCircular)
        } else {
          Image(systemName: "lock.shield.fill").font(.title2)
        }
      case .accessoryInline:
        if let days {
          Label("Renewal \(whenText(days).lowercased())", systemImage: "calendar")
        } else {
          Label("Nothing due soon", systemImage: "checkmark.circle")
        }
      default:
        VStack(alignment: .leading, spacing: 1) {
          Label("Twofold", systemImage: "lock.shield.fill")
            .font(.system(size: 13, weight: .semibold))
          if let days {
            Text("Renewal \(whenText(days).lowercased())")
              .font(.system(size: 15, weight: .semibold))
          } else {
            Text("Nothing due soon")
              .font(.system(size: 15, weight: .semibold))
          }
          if let summary {
            Text("Readiness \(summary.ready) of \(summary.readyTotal)")
              .font(.system(size: 13))
              .foregroundStyle(.secondary)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      }
    }
    .containerBackground(for: .widget) { Color.clear }
  }
}

// MARK: - Widgets

struct ComingUpWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "com.webappslab.twofold.comingup", provider: ComingUpProvider()) {
      entry in
      ComingUpView(entry: entry)
    }
    .configurationDisplayName("Coming Up")
    .description("Your next renewal and how ready your family is. Never shows what's in your vault.")
    .supportedFamilies([.systemSmall, .systemMedium])
  }
}

struct ComingUpAccessoryWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(
      kind: "com.webappslab.twofold.comingup.lock", provider: ComingUpProvider()
    ) { entry in
      ComingUpAccessoryView(entry: entry)
    }
    .configurationDisplayName("Next Renewal")
    .description("Days until your next renewal, on the Lock Screen.")
    .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
  }
}

@available(iOS 18.0, *)
struct ComingUpControl: ControlWidget {
  var body: some ControlWidgetConfiguration {
    StaticControlConfiguration(kind: "com.webappslab.twofold.control.comingup") {
      ControlWidgetButton(action: OpenComingUpIntent()) {
        Label("Twofold", systemImage: "lock.shield.fill")
      }
    }
    .displayName("Open Twofold")
    .description("Opens your family vault to what's coming up.")
  }
}

#if !WIDGET_SNAPSHOT
@main
struct TwofoldWidgetBundle: WidgetBundle {
  var body: some Widget {
    ComingUpWidget()
    ComingUpAccessoryWidget()
    if #available(iOS 18.0, *) {
      ComingUpControl()
    }
  }
}
#endif
