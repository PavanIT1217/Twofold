import AppIntents
import Foundation

/// Shared between the app and the widget extension through an App Group.
/// Widgets can be seen without unlocking, so only due dates and counts are
/// ever stored here: never titles or other vault details.
enum TwofoldShared {
  static let appGroup = "group.com.webappslab.twofold"
  static let summaryKey = "widgetSummary"
  static let launchActionKey = "launchAction"

  static var defaults: UserDefaults? { UserDefaults(suiteName: appGroup) }
}

struct WidgetSummary: Codable {
  /// Upcoming renewal and due dates, `yyyy-MM-dd`.
  var dues: [String]
  var ready: Int
  var readyTotal: Int

  static func load() -> WidgetSummary? {
    guard let data = TwofoldShared.defaults?.data(forKey: TwofoldShared.summaryKey)
    else { return nil }
    return try? JSONDecoder().decode(WidgetSummary.self, from: data)
  }

  static let sample = WidgetSummary(
    dues: [
      Calendar.current.date(byAdding: .day, value: 5, to: .now)!,
      Calendar.current.date(byAdding: .day, value: 22, to: .now)!,
    ].map(format),
    ready: 6,
    readyTotal: 7)

  private static let formatter: DateFormatter = {
    let f = DateFormatter()
    f.calendar = Calendar(identifier: .gregorian)
    f.locale = Locale(identifier: "en_US_POSIX")
    f.dateFormat = "yyyy-MM-dd"
    return f
  }()

  static func format(_ date: Date) -> String { formatter.string(from: date) }

  /// Due dates from [day] on, soonest first.
  func upcoming(from day: Date) -> [Date] {
    let start = Calendar.current.startOfDay(for: day)
    return dues.compactMap { Self.formatter.date(from: $0) }
      .filter { $0 >= start }
      .sorted()
  }

  func daysUntil(_ date: Date, from day: Date) -> Int {
    Calendar.current.dateComponents(
      [.day], from: Calendar.current.startOfDay(for: day), to: date
    ).day ?? 0
  }
}

/// Opens Twofold to what's coming up. Used by the widgets, the Control
/// Center button and Siri.
@available(iOS 16.0, *)
struct OpenComingUpIntent: AppIntent {
  static let title: LocalizedStringResource = "Show What's Coming Up"
  static let description = IntentDescription(
    "Opens Twofold to the renewals and due dates coming up.")
  static let openAppWhenRun = true

  init() {}

  func perform() async throws -> some IntentResult {
    TwofoldShared.defaults?.set("upcoming", forKey: TwofoldShared.launchActionKey)
    return .result()
  }
}
