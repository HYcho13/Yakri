import BackgroundTasks
import Flutter
import UIKit
import firebase_messaging

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    StaffBackgroundRefresh.register()
    FLTFirebaseMessagingPlugin.configureNotificationCenterDelegate()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(
      forPlugin: "PrescriptionTextRecognizer"
    ) {
      PrescriptionTextRecognizer.register(with: registrar)
    }
    if #available(iOS 16.2, *), let registrar = engineBridge.pluginRegistry.registrar(
      forPlugin: "StaffLiveActivityBridge"
    ) {
      StaffLiveActivityBridge.register(with: registrar)
    }
  }
}

/// iOS controls when refresh runs. No push or paid service is enabled.
@available(iOS 13.0, *)
enum StaffBackgroundRefresh {
  private static let identifier = "kr.ac.daelim.yakri.staff.refresh"
  // Process-local only: a cold launch cannot revive a previous account's access.
  private static var enabled = false

  static func register() {
    BGTaskScheduler.shared.register(forTaskWithIdentifier: identifier, using: .main) { task in
      guard let refresh = task as? BGAppRefreshTask else {
        task.setTaskCompleted(success: false)
        return
      }
      handle(refresh)
    }
  }

  static func enable() {
    enabled = true
    schedule()
  }

  static func disable() {
    enabled = false
    BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: identifier)
  }

  private static func schedule() {
    guard enabled else { return }
    let request = BGAppRefreshTaskRequest(identifier: identifier)
    request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)
    do { try BGTaskScheduler.shared.submit(request) }
    catch { /* iOS may decline scheduling; never promise delivery. */ }
  }

  private static func handle(_ task: BGAppRefreshTask) {
    var completed = false
    let finish: (Bool) -> Void = { success in
      guard !completed else { return }
      completed = true
      task.expirationHandler = nil
      if enabled { schedule() }
      task.setTaskCompleted(success: success)
    }
    task.expirationHandler = {
      DispatchQueue.main.async {
        if #available(iOS 16.2, *) { StaffLiveActivityBridge.cancelBackgroundFetch() }
        finish(false)
      }
    }
    guard enabled else { finish(false); return }
    if #available(iOS 16.2, *) {
      guard StaffLiveActivityBridge.hasActiveStaffActivity else {
        disable()
        finish(false)
        return
      }
      StaffLiveActivityBridge.performBackgroundFetch { result in
        finish(result == .newData)
      }
    } else { finish(false) }
  }
}
