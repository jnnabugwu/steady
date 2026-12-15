import AVFoundation
import Flutter
import UIKit

/// The `steady/story_video` platform channel, iOS only (#316): turns the
/// frames Dart renders of the Story card into a short H.264 MP4 in the temp
/// directory, for the share sheet. The Dart side is `MethodChannelStoryVideoEncoder`
/// in `app/lib/story_video.dart`; change both together.
///
/// Methods, one clip at a time:
/// - `begin`, `{"width": Int, "height": Int, "fps": Int}`: starts a clip and
///   answers its file path (`steady-story-<uuid>.mp4` in the temp directory).
/// - `addFrame`, `{"rgba": FlutterStandardTypedData}`: appends one frame of
///   `width * height * 4` straight RGBA bytes, in order.
/// - `finish`: ends the clip and answers its path.
/// - `delete`, `{"path": String}`: removes a clip (and cancels one that's
///   still being written). Dart calls it once the clip was shared.
///
/// Thin: no logic about what's drawn. Nothing is kept past the share: the
/// file is in temp, and Dart deletes it.
enum SteadyStoryVideo {
  private static let queue = DispatchQueue(label: "steady.story_video")
  private static var writer: AVAssetWriter?
  private static var input: AVAssetWriterInput?
  private static var adaptor: AVAssetWriterInputPixelBufferAdaptor?
  private static var url: URL?
  private static var width = 0
  private static var height = 0
  private static var fps = 24
  private static var frames = 0

  static func register(with registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "SteadyStoryVideo") else {
      return
    }
    let channel = FlutterMethodChannel(
      name: "steady/story_video", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      queue.async {
        let reply: (Any?) -> Void = { value in DispatchQueue.main.async { result(value) } }
        handle(call, reply: reply)
      }
    }
  }

  private static func fail(_ reply: (Any?) -> Void, _ message: String) {
    reply(FlutterError(code: "video_failed", message: message, details: nil))
  }

  private static func handle(_ call: FlutterMethodCall, reply: @escaping (Any?) -> Void) {
    let arguments = call.arguments as? [String: Any]
    switch call.method {
    case "begin":
      guard let w = arguments?["width"] as? Int, let h = arguments?["height"] as? Int,
        let f = arguments?["fps"] as? Int, w > 0, h > 0, f > 0
      else {
        fail(reply, "Bad size.")
        return
      }
      cancel()
      let file = URL(fileURLWithPath: NSTemporaryDirectory())
        .appendingPathComponent("steady-story-\(UUID().uuidString).mp4")
      do {
        let writer = try AVAssetWriter(outputURL: file, fileType: .mp4)
        let input = AVAssetWriterInput(
          mediaType: .video,
          outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: w,
            AVVideoHeightKey: h,
            AVVideoCompressionPropertiesKey: [
              AVVideoAverageBitRateKey: 6_000_000,
              AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
            ],
          ])
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
          assetWriterInput: input,
          sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: w,
            kCVPixelBufferHeightKey as String: h,
          ])
        guard writer.canAdd(input) else {
          fail(reply, "Can't write video.")
          return
        }
        writer.add(input)
        guard writer.startWriting() else {
          fail(reply, writer.error?.localizedDescription ?? "Can't start.")
          return
        }
        writer.startSession(atSourceTime: .zero)
        self.writer = writer
        self.input = input
        self.adaptor = adaptor
        self.url = file
        width = w
        height = h
        fps = f
        frames = 0
        reply(file.path)
      } catch {
        fail(reply, error.localizedDescription)
      }
    case "addFrame":
      guard let data = (arguments?["rgba"] as? FlutterStandardTypedData)?.data,
        let input, let adaptor, let writer, data.count == width * height * 4
      else {
        fail(reply, "Bad frame.")
        return
      }
      var waited = 0
      while !input.isReadyForMoreMediaData {
        Thread.sleep(forTimeInterval: 0.005)
        waited += 1
        if waited > 2000 || writer.status == .failed {
          fail(reply, writer.error?.localizedDescription ?? "Encoder stalled.")
          return
        }
      }
      guard let pool = adaptor.pixelBufferPool else {
        fail(reply, "No buffers.")
        return
      }
      var buffer: CVPixelBuffer?
      guard CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer) == kCVReturnSuccess,
        let pixels = buffer
      else {
        fail(reply, "No buffer.")
        return
      }
      CVPixelBufferLockBaseAddress(pixels, [])
      if let base = CVPixelBufferGetBaseAddress(pixels) {
        let rowBytes = CVPixelBufferGetBytesPerRow(pixels)
        data.withUnsafeBytes { (source: UnsafeRawBufferPointer) in
          guard let src = source.baseAddress?.assumingMemoryBound(to: UInt8.self) else { return }
          for y in 0..<height {
            let from = src + y * width * 4
            let to = base.assumingMemoryBound(to: UInt8.self) + y * rowBytes
            for x in 0..<width {
              // RGBA in, BGRA out.
              to[x * 4] = from[x * 4 + 2]
              to[x * 4 + 1] = from[x * 4 + 1]
              to[x * 4 + 2] = from[x * 4]
              to[x * 4 + 3] = 255
            }
          }
        }
      }
      CVPixelBufferUnlockBaseAddress(pixels, [])
      let time = CMTime(value: CMTimeValue(frames), timescale: CMTimeScale(fps))
      if adaptor.append(pixels, withPresentationTime: time) {
        frames += 1
        reply(true)
      } else {
        fail(reply, writer.error?.localizedDescription ?? "Can't append.")
      }
    case "finish":
      guard let writer, let input, let url else {
        fail(reply, "No clip.")
        return
      }
      input.markAsFinished()
      writer.finishWriting {
        let ok = writer.status == .completed
        let message = writer.error?.localizedDescription
        queue.async {
          self.writer = nil
          self.input = nil
          self.adaptor = nil
          self.url = nil
          if ok {
            reply(url.path)
          } else {
            self.fail(reply, message ?? "Can't finish.")
          }
        }
      }
    case "delete":
      if let path = arguments?["path"] as? String {
        if path == url?.path { cancel() }
        try? FileManager.default.removeItem(atPath: path)
      }
      reply(true)
    default:
      reply(FlutterMethodNotImplemented)
    }
  }

  /// Drops a clip still being written.
  private static func cancel() {
    writer?.cancelWriting()
    if let url { try? FileManager.default.removeItem(at: url) }
    writer = nil
    input = nil
    adaptor = nil
    url = nil
  }
}
