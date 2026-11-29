import AppIntents

/// Siri and Spotlight: "Show what's coming up in Twofold".
@available(iOS 16.0, *)
struct TwofoldShortcuts: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: OpenComingUpIntent(),
      phrases: [
        "Show what's coming up in \(.applicationName)",
        "What's due in \(.applicationName)",
        "Open \(.applicationName) renewals",
      ],
      shortTitle: "Coming Up",
      systemImageName: "calendar")
  }
}
