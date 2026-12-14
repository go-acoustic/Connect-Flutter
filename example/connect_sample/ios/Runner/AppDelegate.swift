import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // The E2E suite launches the app with `-connectProfile <name>`, which iOS puts into
    // UserDefaults; lib/connect_profile.dart reads it here.
    let channel = FlutterMethodChannel(
      name: "co.acoustic.connect.connect_sample/launch",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "connectProfile":
        result(UserDefaults.standard.string(forKey: "connectProfile"))
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
