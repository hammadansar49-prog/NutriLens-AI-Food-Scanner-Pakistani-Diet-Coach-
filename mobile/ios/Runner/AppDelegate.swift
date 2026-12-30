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
    let messenger = engineBridge.applicationRegistrar.messenger()
    // The app's private folder, where the login session is saved (as in MainActivity.kt).
    FlutterMethodChannel(name: "nutrilens/storage", binaryMessenger: messenger).setMethodCallHandler { _, result in
      let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
      try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
      result(dir.path)
    }
    FlutterMethodChannel(name: "nutrilens/haptic", binaryMessenger: messenger).setMethodCallHandler { _, result in
      UISelectionFeedbackGenerator().selectionChanged()
      result(nil)
    }
  }
}
