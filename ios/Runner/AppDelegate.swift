import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var pendingResult: FlutterResult?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: "com.cms.esic/aadhaar_face_rd",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )

    channel.setMethodCallHandler { [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
      guard let self = self else { return }

      switch call.method {
      case "isFaceRDInstalled":
        if let url = URL(string: "FaceRDLib://") {
          result(UIApplication.shared.canOpenURL(url))
        } else {
          result(false)
        }
      case "launchFaceRD":
        guard let args = call.arguments as? [String: Any],
              let xml = args["xml"] as? String else {
          result(FlutterError(code: "INVALID_ARGS", message: "XML string argument is missing", details: nil))
          return
        }

        guard let encodedXml = xml.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
          result(FlutterError(code: "ENCODING_FAILED", message: "Failed to encode PID XML", details: nil))
          return
        }

        let urlString = "FaceRDLib://in.gov.uidai.rdservice.face.CAPTURE?request=\(encodedXml)"
        guard let url = URL(string: urlString) else {
          result(FlutterError(code: "INVALID_URL", message: "Invalid FaceRD URL", details: nil))
          return
        }

        if UIApplication.shared.canOpenURL(url) {
          self.pendingResult = result
          UIApplication.shared.open(url, options: [:]) { success in
            if !success {
              self.pendingResult = nil
              result(FlutterError(code: "LAUNCH_FAILED", message: "Failed to open Aadhaar FaceRD app", details: nil))
            }
          }
        } else {
          result(FlutterError(code: "NOT_INSTALLED", message: "Aadhaar FaceRD app is not installed", details: nil))
        }
      case "openExternalUrl":
        guard let args = call.arguments as? [String: Any],
              let urlString = args["url"] as? String,
              let url = URL(string: urlString) else {
          result(false)
          return
        }
        UIApplication.shared.open(url, options: [:]) { success in
          result(success)
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    let scheme = url.scheme?.lowercased() ?? ""
    if scheme == "facerdcallback" || scheme == "face_rddemo" {
      if let components = URLComponents(url: url, resolvingAgainstBaseURL: true),
         let queryItems = components.queryItems {
        for item in queryItems {
          let name = item.name.lowercased()
          if (name == "piddata" || name == "response" || name == "request"),
             let xmlVal = item.value, !xmlVal.isEmpty {
            pendingResult?(xmlVal)
            pendingResult = nil
            return true
          }
        }
      }

      if let pasteboardString = UIPasteboard.general.string,
         pasteboardString.contains("<PidData>") {
        pendingResult?(pasteboardString)
        pendingResult = nil
        return true
      }

      pendingResult?(FlutterError(
        code: "NO_XML_FOUND",
        message: "Redirect received but no PID XML found",
        details: nil
      ))
      pendingResult = nil
      return true
    }

    return super.application(app, open: url, options: options)
  }
}
