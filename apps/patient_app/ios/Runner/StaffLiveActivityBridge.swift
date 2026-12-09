import ActivityKit
import Flutter
import Foundation
import UIKit

/// A local-only activity: never registers push tokens or includes private content.
@available(iOS 16.2, *)
final class StaffLiveActivityBridge: NSObject, FlutterPlugin {
  private static weak var current: StaffLiveActivityBridge?
  private var channel: FlutterMethodChannel?
  private var backgroundFetchGeneration: Int?
  private var generation = 0
  private var backgroundObserver: NSObjectProtocol?

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "kr.ac.daelim.yakri/staff_live_activity", binaryMessenger: registrar.messenger())
    let instance = StaffLiveActivityBridge()
    instance.channel = channel
    current = instance
    registrar.addMethodCallDelegate(instance, channel: channel)
    // Avoid exposing a previous account's display after a cold app restart.
    Task { @MainActor in
      await instance.endAll()
      await instance.endPatientActivities()
    }
    instance.backgroundObserver = NotificationCenter.default.addObserver(
      forName: UIApplication.willResignActiveNotification, object: nil, queue: .main
    ) { [weak instance] _ in
      guard let instance else { return }
      Task { @MainActor in await instance.markInactive() }
    }
  }

  static var hasActiveStaffActivity: Bool {
    current != nil && !Activity<StaffLiveActivityAttributes>.activities.isEmpty
  }

  static func performBackgroundFetch(_ completion: @escaping (UIBackgroundFetchResult) -> Void) {
    guard let bridge = current, let channel = bridge.channel,
          !Activity<StaffLiveActivityAttributes>.activities.isEmpty,
          bridge.backgroundFetchGeneration == nil else {
      completion(.noData)
      return
    }
    let currentGeneration = bridge.generation
    bridge.backgroundFetchGeneration = currentGeneration
    var completed = false
    let finish: (UIBackgroundFetchResult) -> Void = { result in
      guard !completed else { return }
      completed = true
      if bridge.backgroundFetchGeneration == currentGeneration {
        bridge.backgroundFetchGeneration = nil
      }
      completion(result)
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 20) { finish(.failed) }
    channel.invokeMethod("backgroundRefresh", arguments: nil) { result in
      guard bridge.generation == currentGeneration else { finish(.failed); return }
      finish((result as? Bool) == true ? .newData : .failed)
    }
  }

  /// Reject a late background response after the system revokes its time budget.
  static func cancelBackgroundFetch() {
    guard let bridge = current else { return }
    bridge.generation += 1
    bridge.backgroundFetchGeneration = nil
    Task { @MainActor in await bridge.markInactive() }
  }

  private var patientRemoteUpdates = false

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    Task { @MainActor in
      switch call.method {
      case "patientUpdate":
        guard UIApplication.shared.applicationState == .active,
              let arguments = call.arguments as? [String: Any],
              let phase = arguments["phase"] as? String,
              ["waiting", "received", "answered", "answered_demo", "cancelled", "expired", "unavailable"].contains(phase) else {
          result(false); return
        }
        let now = Date()
        let validUntil = (arguments["validUntilMillis"] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue / 1000) }
        let staleDate = min(now.addingTimeInterval(60), validUntil ?? now.addingTimeInterval(60))
        let style = UIApplication.shared.connectedScenes
          .compactMap { $0 as? UIWindowScene }
          .flatMap { $0.windows }
          .first(where: { $0.isKeyWindow })?.traitCollection.userInterfaceStyle
          ?? UITraitCollection.current.userInterfaceStyle
        let appearance = style == .light ? "light" : "dark"
        let candidate = arguments["medicineSummary"] as? String
        let summary = candidate.flatMap { value -> String? in
          let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
          guard !trimmed.isEmpty, trimmed.utf8.count <= 256,
                trimmed.rangeOfCharacter(from: .controlCharacters) == nil else { return nil }
          return trimmed
        }
        let content = ActivityContent(state: PatientInquiryActivityAttributes.ContentState(phase: phase, checkedAt: now, appearance: appearance, medicineSummary: summary), staleDate: staleDate)
        let remote = arguments["remoteUpdates"] as? Bool ?? false
        if remote != patientRemoteUpdates {
          await endPatientActivities()
          patientRemoteUpdates = remote
        }
        let activities = Activity<PatientInquiryActivityAttributes>.activities
        if activities.isEmpty {
          guard ActivityAuthorizationInfo().areActivitiesEnabled else { result(false); return }
          do { _ = try Activity.request(attributes: PatientInquiryActivityAttributes(), content: content, pushType: remote ? .token : nil) }
          catch { result(false); return }
        } else {
          for activity in activities { await activity.update(content) }
        }
        result(true)
      case "patientActivityToken":
        let token = patientRemoteUpdates ? Activity<PatientInquiryActivityAttributes>.activities.first?.pushToken : nil
        result(token?.map { String(format: "%02x", $0) }.joined())
      case "patientStop":
        patientRemoteUpdates = false
        await endPatientActivities()
        result(true)
      case "status":
        result(["supported": ActivityAuthorizationInfo().areActivitiesEnabled,
                "active": !Activity<StaffLiveActivityAttributes>.activities.isEmpty])
      case "start":
        guard UIApplication.shared.applicationState == .active else {
          result(FlutterError(code: "foreground_required", message: "업무 화면이 열려 있을 때 시작해 주세요.", details: nil)); return
        }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
          result(FlutterError(code: "disabled", message: "기기 설정에서 실시간 현황을 허용해 주세요.", details: nil)); return
        }
        guard Activity<StaffLiveActivityAttributes>.activities.isEmpty else {
          StaffBackgroundRefresh.enable()
          result(true); return
        }
        let started = generation
        do {
          let activity = try Activity.request(
            attributes: StaffLiveActivityAttributes(),
            content: ActivityContent(state: .init(lastConfirmedAt: nil, isWatching: false, pendingCount: nil), staleDate: Date()),
            pushType: nil
          )
          if started != generation {
            await activity.end(nil, dismissalPolicy: .immediate)
            result(false); return
          }
          StaffBackgroundRefresh.enable()
          result(true)
        } catch {
          result(FlutterError(code: "start_failed", message: "실시간 현황을 시작하지 못했어요. 기기 설정을 확인해 주세요.", details: nil))
        }
      case "confirmed", "backgroundConfirmed":
        let allowed = call.method == "backgroundConfirmed"
          ? backgroundFetchGeneration == generation
          : UIApplication.shared.applicationState == .active
        guard allowed,
              let arguments = call.arguments as? [String: Any],
              let millis = arguments["epochMillis"] as? NSNumber,
              let count = arguments["pendingCount"] as? NSNumber,
              count.intValue >= 0, count.intValue <= 50 else { result(false); return }
        let date = Date(timeIntervalSince1970: millis.doubleValue / 1000)
        guard date <= Date().addingTimeInterval(5), date >= Date().addingTimeInterval(-86400) else { result(false); return }
        let content = ActivityContent(state: StaffLiveActivityAttributes.ContentState(lastConfirmedAt: date, isWatching: true, pendingCount: count.intValue), staleDate: date.addingTimeInterval(60))
        for activity in Activity<StaffLiveActivityAttributes>.activities { await activity.update(content) }
        result(true)
      case "invalidate":
        await markInactive()
        result(true)
      case "stop":
        await endAll()
        result(true)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  @MainActor
  private func endPatientActivities() async {
    for activity in Activity<PatientInquiryActivityAttributes>.activities {
      await activity.end(nil, dismissalPolicy: .immediate)
    }
  }

  @MainActor
  private func endAll() async {
    StaffBackgroundRefresh.disable()
    generation += 1
    backgroundFetchGeneration = nil
    for activity in Activity<StaffLiveActivityAttributes>.activities {
      await activity.end(nil, dismissalPolicy: .immediate)
    }
  }

  @MainActor
  private func markInactive() async {
    for activity in Activity<StaffLiveActivityAttributes>.activities {
      let state = StaffLiveActivityAttributes.ContentState(lastConfirmedAt: activity.content.state.lastConfirmedAt, isWatching: false, pendingCount: nil)
      await activity.update(ActivityContent(state: state, staleDate: Date()))
    }
  }
}
