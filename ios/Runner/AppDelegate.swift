import Flutter
import UIKit
import Vision
import CoreML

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
      // 1. Apple's general image AI: whole photo, then its middle.
      var best: [String: Float] = [:]
      var lastError: Error?
      let crops: [CGRect] = [
        CGRect(x: 0, y: 0, width: 1, height: 1),
        CGRect(x: 0.2, y: 0.2, width: 0.6, height: 0.6),
      ]
      for crop in crops {
        let request = VNClassifyImageRequest()
        request.regionOfInterest = crop
        let handler = VNImageRequestHandler(cgImage: cg, orientation: orientation, options: [:])
        do {
          try handler.perform([request])
          for o in request.results ?? [] where o.confidence > 0.01 {
            best[o.identifier] = max(best[o.identifier] ?? 0, o.confidence)
          }
        } catch {
          lastError = error
        }
      }
      // 2. The food photo model (about 2,000 dishes), on the phone too.
      var dishes: [String: Float] = [:]
      if let model = FoodVisionPlugin.foodModel() {
        for crop in [VNImageCropAndScaleOption.centerCrop, .scaleFill] {
          let request = VNCoreMLRequest(model: model)
          request.imageCropAndScaleOption = crop
          let handler = VNImageRequestHandler(cgImage: cg, orientation: orientation, options: [:])
          do {
            try handler.perform([request])
            for o in (request.results as? [VNClassificationObservation] ?? []).prefix(15)
            where o.confidence > 0.01 && o.identifier != "__background__" {
              dishes[o.identifier] = max(dishes[o.identifier] ?? 0, o.confidence)
            }
          } catch {
            lastError = error
          }
        }
      }
      if best.isEmpty && dishes.isEmpty, let error = lastError {
        DispatchQueue.main.async {
          result(FlutterError(code: "vision_failed", message: error.localizedDescription, details: nil))
        }
        return
      }
      let labels = best.sorted { $0.value > $1.value }.prefix(60)
        .map { ["label": $0.key, "confidence": Double($0.value)] as [String: Any] }
      let dishList = dishes.sorted { $0.value > $1.value }.prefix(15)
        .map { ["label": $0.key, "confidence": Double($0.value), "kind": "dish"] as [String: Any] }
      DispatchQueue.main.async { result(Array(dishList) + Array(labels)) }
    }
  }

  private static var cachedModel: VNCoreMLModel?
  private static let modelLock = NSLock()

  /// Loads the food model from the app's files, compiling it once on first use.
  static func foodModel() -> VNCoreMLModel? {
    modelLock.lock()
    defer { modelLock.unlock() }
    if let m = cachedModel { return m }
    let key = FlutterDartProject.lookupKey(forAsset: "assets/model/food.mlmodel")
    guard let path = Bundle.main.path(forResource: key, ofType: nil) else { return nil }
    do {
      let fm = FileManager.default
      let dir = try fm.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
      let compiled = dir.appendingPathComponent("food_v1.mlmodelc")
      if !fm.fileExists(atPath: compiled.path) {
        let tmp = try MLModel.compileModel(at: URL(fileURLWithPath: path))
        try? fm.removeItem(at: compiled)
        try fm.moveItem(at: tmp, to: compiled)
      }
      let ml = try MLModel(contentsOf: compiled)
      let vm = try VNCoreMLModel(for: ml)
      cachedModel = vm
      return vm
    } catch {
      return nil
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
