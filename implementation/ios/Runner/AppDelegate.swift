// iOS application/implicit-engine lifecycle adapter. Registers Flutter plugins when the
// engine becomes available; it does not implement background reminders or synchronization.
//
import Flutter
import UIKit

/// Native lifecycle owner delegating application behavior to Flutter.
@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  /// Forwards launch options to Flutter without initializing a second engine.
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// Registers generated plugins against the engine-provided registry exactly here.
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
