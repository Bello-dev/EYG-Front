import Flutter
import QuickLook
import UIKit
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate,
  UIDocumentPickerDelegate, QLPreviewControllerDataSource, QLPreviewControllerDelegate {
  private let syncIdentifier = "org.educateyounggirls.omundu.offline-sync"
  private var exportResult: FlutterResult?
  private var exportDirectory: URL?
  private var previewURL: URL?
  private var examProtected = false
  private var privacyShield: UIView?
  private var captureObserver: NSObjectProtocol?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    WorkmanagerPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }
    WorkmanagerPlugin.registerPeriodicTask(
      withIdentifier: syncIdentifier, frequency: NSNumber(value: 15 * 60)
    )
    captureObserver = NotificationCenter.default.addObserver(
      forName: UIScreen.capturedDidChangeNotification, object: nil, queue: .main
    ) { [weak self] _ in
      self?.updateExamPrivacyShield()
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()
    FlutterMethodChannel(
      name: "org.educateyounggirls.omundu/exam_screen_guard", binaryMessenger: messenger
    ).setMethodCallHandler { [weak self] call, result in
      guard call.method == "enable" || call.method == "disable" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.examProtected = call.method == "enable"
      self?.updateExamPrivacyShield()
      result(nil)
    }
    FlutterMethodChannel(
      name: "org.educateyounggirls.omundu/pdf", binaryMessenger: messenger
    ).setMethodCallHandler { [weak self] call, result in
      guard call.method == "openFile" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.openPDF(call.arguments, result: result)
    }
    FlutterMethodChannel(
      name: "org.educateyounggirls.omundu/downloads", binaryMessenger: messenger
    ).setMethodCallHandler { [weak self] call, result in
      guard call.method == "saveToDownloads" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.exportFile(call.arguments, result: result)
    }
  }

  private var activeWindow: UIWindow? {
    UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }.first { $0.isKeyWindow }
  }

  private var presenter: UIViewController? {
    var controller = activeWindow?.rootViewController
    while let presented = controller?.presentedViewController {
      controller = presented
    }
    return controller
  }

  // Public APIs cover recording and app-switcher snapshots. iOS cannot prevent
  // every still screenshot of arbitrary views with a supported public API.
  func updateExamPrivacyShield(inactive: Bool? = nil) {
    guard let window = activeWindow else { return }
    let isInactive = inactive ?? (window.windowScene?.activationState != .foregroundActive)
    let shouldCover = examProtected && (isInactive || window.screen.isCaptured)
    if shouldCover && privacyShield == nil {
      let shield = UIView(frame: window.bounds)
      shield.backgroundColor = .systemBackground
      shield.autoresizingMask = [.flexibleWidth, .flexibleHeight]
      window.addSubview(shield)
      privacyShield = shield
    } else if !shouldCover {
      privacyShield?.removeFromSuperview()
      privacyShield = nil
    }
  }

  private func openPDF(_ arguments: Any?, result: @escaping FlutterResult) {
    guard let args = arguments as? [String: Any],
      let path = args["path"] as? String,
      FileManager.default.fileExists(atPath: path), let controller = presenter
    else {
      result(FlutterError(code: "pdf_unavailable", message: "PDF is unavailable.", details: nil))
      return
    }
    do {
      let folder = FileManager.default.temporaryDirectory
        .appendingPathComponent("omundu-preview", isDirectory: true)
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
      let target = folder.appendingPathComponent("\(UUID().uuidString).pdf")
      try FileManager.default.copyItem(at: URL(fileURLWithPath: path), to: target)
      previewURL = target
      let preview = QLPreviewController()
      preview.dataSource = self
      preview.delegate = self
      controller.present(preview, animated: true) { result(true) }
    } catch {
      result(FlutterError(code: "pdf_open_failed", message: error.localizedDescription, details: nil))
    }
  }

  func numberOfPreviewItems(in controller: QLPreviewController) -> Int {
    previewURL == nil ? 0 : 1
  }

  func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
    previewURL! as NSURL
  }

  func previewControllerDidDismiss(_ controller: QLPreviewController) {
    if let url = previewURL { try? FileManager.default.removeItem(at: url) }
    previewURL = nil
  }

  private func exportFile(_ arguments: Any?, result: @escaping FlutterResult) {
    guard exportResult == nil else {
      result(FlutterError(code: "export_busy", message: "An export is already open.", details: nil))
      return
    }
    guard let args = arguments as? [String: Any],
      let path = args["path"] as? String, let filename = args["filename"] as? String,
      FileManager.default.fileExists(atPath: path), let controller = presenter
    else {
      result(FlutterError(code: "export_unavailable", message: "File is unavailable.", details: nil))
      return
    }
    do {
      let folder = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString, isDirectory: true)
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
      exportDirectory = folder
      let target = folder.appendingPathComponent((filename as NSString).lastPathComponent)
      try FileManager.default.copyItem(at: URL(fileURLWithPath: path), to: target)
      exportResult = result
      let picker = UIDocumentPickerViewController(forExporting: [target], asCopy: true)
      picker.delegate = self
      controller.present(picker, animated: true)
    } catch {
      finishExport()
      result(FlutterError(code: "export_failed", message: error.localizedDescription, details: nil))
    }
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    let callback = exportResult
    finishExport()
    callback?(["location": urls.first?.lastPathComponent ?? "", "opened": false])
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    let callback = exportResult
    finishExport()
    callback?(FlutterError(code: "export_cancelled", message: nil, details: nil))
  }

  private func finishExport() {
    exportResult = nil
    if let folder = exportDirectory { try? FileManager.default.removeItem(at: folder) }
    exportDirectory = nil
  }
}

// Kept in this compiled source file so the existing Runner target includes it.
class SceneDelegate: FlutterSceneDelegate {
  override func sceneWillResignActive(_ scene: UIScene) {
    (UIApplication.shared.delegate as? AppDelegate)?.updateExamPrivacyShield(inactive: true)
    super.sceneWillResignActive(scene)
  }

  override func sceneDidBecomeActive(_ scene: UIScene) {
    super.sceneDidBecomeActive(scene)
    (UIApplication.shared.delegate as? AppDelegate)?.updateExamPrivacyShield(inactive: false)
  }
}

