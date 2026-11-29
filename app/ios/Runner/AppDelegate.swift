import Flutter
import UIKit
import UserNotifications
import WidgetKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "TwofoldWidgets") {
      registerWidgetChannel(messenger: registrar.messenger())
    }
  }

  /// Lets Dart publish the widget summary and pick up launch actions from
  /// widgets, the Control Center button and Siri.
  private func registerWidgetChannel(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "twofold/widgets", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      let defaults = TwofoldShared.defaults
      switch call.method {
      case "update":
        if let args = call.arguments as? [String: Any],
          let data = try? JSONSerialization.data(withJSONObject: args)
        {
          defaults?.set(data, forKey: TwofoldShared.summaryKey)
        }
        WidgetCenter.shared.reloadAllTimelines()
        result(nil)
      case "clear":
        defaults?.removeObject(forKey: TwofoldShared.summaryKey)
        WidgetCenter.shared.reloadAllTimelines()
        result(nil)
      case "takeLaunchAction":
        let action = defaults?.string(forKey: TwofoldShared.launchActionKey)
        defaults?.removeObject(forKey: TwofoldShared.launchActionKey)
        result(action)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
