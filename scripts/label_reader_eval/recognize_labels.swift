// Runs Apple's Vision text recognition over nutrition-panel photos on a Mac,
// with the same request the app makes on the iPhone
// (`app/ios/Runner/LabelReaderChannel.swift`: `VNRecognizeTextRequest`,
// accurate, language correction on, US English), and prints what it read in
// the `steady/label_reader` channel's shape: one entry per photo, with each
// piece of text and its box (0 to 1, top-left origin).
//
// It builds the label reader's test set (#239), which
// `features/food_log/food_log_data/test/nutrition_label_eval_test.dart`
// scores against Open Food Facts' recorded values:
//
//   swift scripts/label_reader_eval/recognize_labels.swift <images dir> > out.json
//
// Each photo is `<barcode>.jpg`. Keep downloaded photos outside the repo:
// they're data, not code.
import CoreGraphics
import Foundation
import ImageIO
import Vision

let dir = URL(fileURLWithPath: CommandLine.arguments[1])
let files = try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)
  .filter { $0.pathExtension.lowercased() == "jpg" }
  .sorted { $0.lastPathComponent < $1.lastPathComponent }

var results: [[String: Any]] = []
for file in files {
  guard let source = CGImageSourceCreateWithURL(file as CFURL, nil),
    let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
  else { continue }
  let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
  let raw = properties?[kCGImagePropertyOrientation] as? UInt32 ?? 1
  let orientation = CGImagePropertyOrientation(rawValue: raw) ?? .up

  let request = VNRecognizeTextRequest()
  request.recognitionLevel = .accurate
  request.usesLanguageCorrection = true
  request.recognitionLanguages = ["en-US"]
  let handler = VNImageRequestHandler(cgImage: image, orientation: orientation)
  try handler.perform([request])
  let observations = (request.results ?? []).compactMap { observation -> [String: Any]? in
    guard let text = observation.topCandidates(1).first?.string else { return nil }
    let box = observation.boundingBox
    return [
      "text": text,
      "x": box.minX, "y": 1 - box.maxY, "w": box.width, "h": box.height,
    ]
  }
  results.append([
    "code": file.deletingPathExtension().lastPathComponent, "observations": observations,
  ])
}
let data = try JSONSerialization.data(withJSONObject: results, options: [.sortedKeys])
FileHandle.standardOutput.write(data)
