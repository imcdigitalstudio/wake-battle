import Flutter
import UIKit
import Vision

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
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "SpoonlyFoodVision") {
      FoodVisionPlugin.register(with: registrar)
    }
  }
}

/// Names the foods in a photo with Apple's built-in image AI (Vision).
/// Runs on the phone: free, no internet, the photo never leaves the phone.
class FoodVisionPlugin: NSObject, FlutterPlugin {
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "spoonly/vision", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(FoodVisionPlugin(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "classify",
          let args = call.arguments as? [String: Any],
          let data = args["image"] as? FlutterStandardTypedData,
          let image = UIImage(data: data.data),
          let cg = image.cgImage else {
      result(FlutterError(code: "bad_args", message: "No image", details: nil))
      return
    }
    let orientation = CGImagePropertyOrientation(image.imageOrientation)
    DispatchQueue.global(qos: .userInitiated).async {
      let request = VNClassifyImageRequest()
      let handler = VNImageRequestHandler(cgImage: cg, orientation: orientation, options: [:])
      do {
        try handler.perform([request])
        let found = (request.results ?? [])
          .filter { $0.confidence > 0.02 }
          .prefix(40)
          .map { ["label": $0.identifier, "confidence": Double($0.confidence)] }
        DispatchQueue.main.async { result(Array(found)) }
      } catch {
        DispatchQueue.main.async {
          result(FlutterError(code: "vision_failed", message: error.localizedDescription, details: nil))
        }
      }
    }
  }
}

extension CGImagePropertyOrientation {
  init(_ o: UIImage.Orientation) {
    switch o {
    case .up: self = .up
    case .down: self = .down
    case .left: self = .left
    case .right: self = .right
    case .upMirrored: self = .upMirrored
    case .downMirrored: self = .downMirrored
    case .leftMirrored: self = .leftMirrored
    case .rightMirrored: self = .rightMirrored
    @unknown default: self = .up
    }
  }
}
