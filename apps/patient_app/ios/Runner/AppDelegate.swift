import BackgroundTasks
import Flutter
import UIKit
import WebKit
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
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "YakriCounterPreview") {
      registrar.register(
        CounterPreviewFactory(messenger: registrar.messenger()),
        withId: "yakri/counter-preview"
      )
    }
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

private final class CounterPreviewFactory: NSObject, FlutterPlatformViewFactory {
  let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) { self.messenger = messenger }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier id: Int64, arguments args: Any?)
    -> FlutterPlatformView {
    CounterPreviewView(frame: frame, id: id, html: args as? String ?? "", messenger: messenger)
  }
}

private final class CounterPreviewView: NSObject, FlutterPlatformView,
  WKNavigationDelegate {
  private let webView: WKWebView
  private var initialLoad = true
  private let handler: CounterPreviewMessageHandler

  init(frame: CGRect, id: Int64, html: String, messenger: FlutterBinaryMessenger) {
    let config = WKWebViewConfiguration()
    config.websiteDataStore = .nonPersistent()
    webView = WKWebView(frame: frame, configuration: config)
    let channel = FlutterMethodChannel(name: "yakri/counter-preview/\(id)", binaryMessenger: messenger)
    handler = CounterPreviewMessageHandler(channel: channel)
    super.init()
    handler.webView = webView
    config.userContentController.add(handler, name: "yakriCounter")
    webView.navigationDelegate = self
    webView.scrollView.contentInsetAdjustmentBehavior = .never
    webView.scrollView.bounces = false
    webView.loadHTMLString(html, baseURL: nil)
  }

  func view() -> UIView { webView }

  func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
    handler.mark("failed")
  }

  func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!,
    withError error: Error) {
    handler.mark("failed")
  }

  func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
    decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
    let allowed = initialLoad && action.request.url?.absoluteString == "about:blank"
    if allowed { initialLoad = false }
    decisionHandler(allowed ? .allow : .cancel)
  }
}

private final class CounterPreviewMessageHandler: NSObject, WKScriptMessageHandler {
  private let channel: FlutterMethodChannel
  private var state = "loading"
  weak var webView: WKWebView?

  init(channel: FlutterMethodChannel) {
    self.channel = channel
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "startupState" { result(self?.state) }
      else { result(FlutterMethodNotImplemented) }
    }
  }

  deinit { channel.setMethodCallHandler(nil) }

  func mark(_ nextState: String) {
    state = nextState
    channel.invokeMethod("startupChanged", arguments: nextState)
  }

  func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
    guard message.frameInfo.isMainFrame else { return }
    if let request = message.body as? [String: Any], let id = request["requestId"] as? Int {
      channel.invokeMethod("liveRequest", arguments: request) { [weak self] result in
        let payload = result as? [String: Any] ?? ["error": "업무 세션을 확인해 주세요."]
        self?.webView?.callAsyncJavaScript(
          "window.yakriLiveResult(id, payload)",
          arguments: ["id": id, "payload": payload], in: nil, in: .page, completionHandler: nil
        )
      }
      return
    }
    guard let action = message.body as? String else { return }
    switch action {
    case "openPayment", "openWorkspace": channel.invokeMethod(action, arguments: nil)
    case "terminalReady": mark("ready")
    default: break
    }
  }
}
