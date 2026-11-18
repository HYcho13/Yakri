// macOS Apple Vision smoke test using the same language/accuracy settings as iOS.
// This is not a physical iPhone camera test or model training.
import Foundation
import Vision
import ImageIO

guard CommandLine.arguments.count == 3 else {
  fputs("usage: recognize_stock_vision image.png output.json\n", stderr); exit(2)
}
let source = URL(fileURLWithPath: CommandLine.arguments[1])
let request = VNRecognizeTextRequest()
request.recognitionLevel = .accurate
request.recognitionLanguages = ["ko-KR", "en-US"]
request.usesLanguageCorrection = false
request.revision = VNRecognizeTextRequestRevision3
do {
  try VNImageRequestHandler(url: source).perform([request])
} catch {
  fputs("Apple Vision recognition unavailable: \(error.localizedDescription)\n", stderr)
  exit(1)
}
let lines = (request.results ?? []).compactMap { observation -> [String: Any]? in
  guard let candidate = observation.topCandidates(1).first else { return nil }
  return ["text":candidate.string,"confidence":candidate.confidence,
          "left":observation.boundingBox.minX,"top":1-observation.boundingBox.maxY,
          "width":observation.boundingBox.width,"height":observation.boundingBox.height]
}
let data = try JSONSerialization.data(withJSONObject:["engine":"Apple Vision macOS revision3", "image": source.lastPathComponent, "lines":lines], options:[.prettyPrinted,.sortedKeys])
try data.write(to:URL(fileURLWithPath:CommandLine.arguments[2]))
print("\(source.lastPathComponent): \(lines.count) recognized regions")
