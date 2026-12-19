import AVFoundation
import QuartzCore

/// Lays the tortoise's see-through frames over a video (#329). AVFoundation
/// only, no Flutter or UIKit, so it can be run and checked on a Mac.
enum DanceVideoComposer {
  /// The longest video made, in seconds.
  static let maxSeconds = 60.0

  struct Placement {
    /// The frame's centre, as fractions of the video (top-left origin).
    var x: CGFloat
    var y: CGFloat
    /// The frame's height, as a fraction of the video's.
    var height: CGFloat
  }

  struct ComposeError: Error {
    let message: String
  }

  /// [image] drawn into an 8-bit, premultiplied sRGB bitmap. A PNG from
  /// ImageIO is decoded lazily with straight alpha, and the export's Core
  /// Animation renderer on the iPhone drew that as a black box.
  static func renderable(_ image: CGImage) -> CGImage? {
    guard
      let space = CGColorSpace(name: CGColorSpace.sRGB),
      let context = CGContext(
        data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
        bytesPerRow: 0, space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return nil }
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    return context.makeImage()
  }

  /// Writes `input` with `frames` looping over it (at `fps`) to `output`, an
  /// MP4 with the input's sound, upright, at most 1920 on its long side.
  static func compose(
    input: URL, frames: [CGImage], fps: Int, placement: Placement, output: URL
  ) async throws {
    guard let first = frames.first, fps > 0 else {
      throw ComposeError(message: "No frames.")
    }
    let asset = AVURLAsset(url: input)
    guard let video = try await asset.loadTracks(withMediaType: .video).first else {
      throw ComposeError(message: "No video.")
    }
    let duration = try await asset.load(.duration)
    let length = CMTimeMinimum(
      duration, CMTime(seconds: maxSeconds, preferredTimescale: 600))
    let range = CMTimeRange(start: .zero, duration: length)

    let composition = AVMutableComposition()
    guard
      let track = composition.addMutableTrack(
        withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)
    else { throw ComposeError(message: "Can't compose.") }
    try track.insertTimeRange(range, of: video, at: .zero)
    if let audio = try await asset.loadTracks(withMediaType: .audio).first,
      let sound = composition.addMutableTrack(
        withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)
    {
      try sound.insertTimeRange(range, of: audio, at: .zero)
    }

    // Upright: the camera records sideways and says how to turn it.
    let (natural, transform) = try await video.load(.naturalSize, .preferredTransform)
    let turned = CGRect(origin: .zero, size: natural).applying(transform)
    let scale = min(1, 1920 / max(turned.width, turned.height))
    let size = CGSize(
      width: (turned.width * scale / 2).rounded() * 2,
      height: (turned.height * scale / 2).rounded() * 2)

    let layer = AVMutableVideoCompositionLayerInstruction(assetTrack: track)
    layer.setTransform(
      transform
        .concatenating(CGAffineTransform(translationX: -turned.minX, y: -turned.minY))
        .concatenating(CGAffineTransform(scaleX: scale, y: scale)),
      at: .zero)
    let instruction = AVMutableVideoCompositionInstruction()
    instruction.timeRange = range
    instruction.layerInstructions = [layer]

    let videoLayer = CALayer()
    videoLayer.frame = CGRect(origin: .zero, size: size)

    let height = placement.height * size.height
    let width = height * CGFloat(first.width) / CGFloat(first.height)
    let tortoise = CALayer()
    // Core Animation's origin is bottom-left here; the placement's is top-left.
    tortoise.frame = CGRect(
      x: placement.x * size.width - width / 2,
      y: (1 - placement.y) * size.height - height / 2,
      width: width, height: height)
    tortoise.contents = first
    let dance = CAKeyframeAnimation(keyPath: "contents")
    dance.values = frames
    dance.calculationMode = .discrete
    // Discrete mode wants one more key time than values.
    dance.keyTimes = (0...frames.count).map { NSNumber(value: Double($0) / Double(frames.count)) }
    dance.duration = Double(frames.count) / Double(fps)
    dance.repeatCount = .greatestFiniteMagnitude
    dance.beginTime = AVCoreAnimationBeginTimeAtZero
    dance.isRemovedOnCompletion = false
    tortoise.add(dance, forKey: "dance")

    let parent = CALayer()
    parent.frame = videoLayer.frame
    parent.addSublayer(videoLayer)
    parent.addSublayer(tortoise)

    let videoComposition = AVMutableVideoComposition()
    videoComposition.renderSize = size
    videoComposition.frameDuration = CMTime(value: 1, timescale: 30)
    videoComposition.instructions = [instruction]
    // Standard range, so an HDR video from the library doesn't wash him out.
    videoComposition.colorPrimaries = AVVideoColorPrimaries_ITU_R_709_2
    videoComposition.colorTransferFunction = AVVideoTransferFunction_ITU_R_709_2
    videoComposition.colorYCbCrMatrix = AVVideoYCbCrMatrix_ITU_R_709_2
    videoComposition.animationTool = AVVideoCompositionCoreAnimationTool(
      postProcessingAsVideoLayer: videoLayer, in: parent)

    guard
      let export = AVAssetExportSession(
        asset: composition, presetName: AVAssetExportPresetHighestQuality)
    else { throw ComposeError(message: "Can't export.") }
    export.videoComposition = videoComposition
    export.outputURL = output
    export.outputFileType = .mp4
    export.shouldOptimizeForNetworkUse = true
    await export.export()
    guard export.status == .completed else {
      throw ComposeError(message: export.error?.localizedDescription ?? "Export failed.")
    }
  }
}
