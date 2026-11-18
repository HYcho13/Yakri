import Flutter
import UIKit
import Vision

/// 기기 내 처방전 글자 인식. Apple Vision으로 구현한다.
///
/// Google ML Kit을 쓰지 않는 이유: ML Kit의 iOS 바이너리는 시뮬레이터용으로 x86_64
/// 슬라이스만 제공하고, `MLKitVision` podspec이 `user_target_xcconfig`로
/// `EXCLUDED_ARCHS[sdk=iphonesimulator*] = arm64`를 앱 타겟에까지 강제한다. 그 결과
/// Apple Silicon에서는 앱 전체가 x86_64로 빌드되어 arm64 시뮬레이터에 설치되지 않았다.
/// Vision은 OS에 포함된 시스템 프레임워크라 이 제약이 없다.
///
/// 이미지는 기기를 벗어나지 않는다. 호출자가 임시 파일을 즉시 삭제한다.
final class PrescriptionTextRecognizer: NSObject, FlutterPlugin {
  private static let channelName = "kr.ac.daelim.yakri/prescription_ocr"

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: channelName,
      binaryMessenger: registrar.messenger()
    )
    registrar.addMethodCallDelegate(PrescriptionTextRecognizer(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "recognizeLines" || call.method == "recognizeInventoryBlocks" else {
      result(FlutterMethodNotImplemented)
      return
    }
    guard
      let arguments = call.arguments as? [String: Any],
      let path = arguments["path"] as? String
    else {
      result(
        FlutterError(
          code: "missing_path",
          message: "인식할 이미지 경로가 필요합니다.",
          details: nil
        )
      )
      return
    }
    recognizeLines(atPath: path, inventory: call.method == "recognizeInventoryBlocks", result: result)
  }

  private func recognizeLines(atPath path: String, inventory: Bool, result: @escaping FlutterResult) {
    guard
      let image = UIImage(contentsOfFile: path),
      let cgImage = image.cgImage
    else {
      result(
        FlutterError(
          code: "unreadable_image",
          message: "이미지를 열지 못했습니다.",
          details: nil
        )
      )
      return
    }

    let orientation = Self.cgOrientation(from: image.imageOrientation)

    DispatchQueue.global(qos: .userInitiated).async {
      let request = VNRecognizeTextRequest()
      request.recognitionLevel = .accurate
      // 한국어는 revision 3(iOS 16+)부터 지원한다. 처방전에 섞이는 영문 약품명을 위해
      // en-US를 함께 둔다.
      request.recognitionLanguages = ["ko-KR", "en-US"]
      request.usesLanguageCorrection = !inventory
      if inventory { request.revision = VNRecognizeTextRequestRevision3 }

      do {
        let handler = VNImageRequestHandler(
          cgImage: cgImage,
          orientation: orientation,
          options: [:]
        )
        try handler.perform([request])
        if inventory {
          let observations = request.results ?? []
          if observations.count > 2000 || observations.reduce(0, { $0 + ($1.topCandidates(1).first?.string.count ?? 0) }) > 100000 {
            DispatchQueue.main.async {
              result(FlutterError(code: "inventory_ocr_too_large", message: "표를 나눠 촬영해 주세요.", details: nil))
            }
            return
          }
          let blocks: [[String: Any]] = observations.compactMap { observation in
            guard let candidate = observation.topCandidates(1).first else { return nil }
            let box = observation.boundingBox
            return [
              "text": candidate.string,
              "left": box.minX, "top": 1 - box.maxY,
              "width": box.width, "height": box.height
            ]
          }
          DispatchQueue.main.async { result(blocks) }
        } else {
          let lines = (request.results ?? []).compactMap {
            $0.topCandidates(1).first?.string
          }
          DispatchQueue.main.async { result(lines) }
        }
      } catch {
        DispatchQueue.main.async {
          result(
            FlutterError(
              code: "recognition_failed",
              message: error.localizedDescription,
              details: nil
            )
          )
        }
      }
    }
  }

  private static func cgOrientation(
    from orientation: UIImage.Orientation
  ) -> CGImagePropertyOrientation {
    switch orientation {
    case .up: return .up
    case .down: return .down
    case .left: return .left
    case .right: return .right
    case .upMirrored: return .upMirrored
    case .downMirrored: return .downMirrored
    case .leftMirrored: return .leftMirrored
    case .rightMirrored: return .rightMirrored
    @unknown default: return .up
    }
  }
}
