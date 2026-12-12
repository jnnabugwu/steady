import Flutter
import UIKit
import VisionKit

/// Scans a product's barcode on the iPhone (#238): the `steady/barcode`
/// method channel. The Dart side is `MethodChannelBarcodeScanner` in
/// `features/food_log/food_log_data` (contract: `BarcodeScannerChannel`);
/// change both together. No macOS twin: food logging is iPhone only.
///
/// **Nothing is photographed or kept.** VisionKit's live scanner reads the
/// camera's preview on the iPhone; only the barcode's digits go to Dart,
/// which checks them and looks them up in Open Food Facts.
///
/// **Thin on purpose.** Asks for the camera (shared with the label reader:
/// `SteadyCamera`), shows `DataScannerViewController` for EAN-13 (which
/// includes UPC-A) and UPC-E, and closes it on the first code it reads.
/// Checking and normalizing the code is Dart's (`normalizeBarcode`).
///
/// Method `scan`: answers `{status: scanned, code, symbology: ean13 | upce}`,
/// `{status: cancelled}`, or an error: `cameraDenied`, `cameraUnavailable`
/// (also: this iPhone can't run the scanner) or `recognitionFailed`.
@MainActor
final class SteadyBarcodeChannel: NSObject, DataScannerViewControllerDelegate {
  /// Kept alive for the app's run; the channel holds only its handler.
  private static var shared: SteadyBarcodeChannel?

  /// Registers the channel. Called once from `AppDelegate`, next to the
  /// other runner-adjacent channels.
  static func register(with registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "SteadyBarcodeChannel") else {
      return
    }
    let instance = SteadyBarcodeChannel()
    shared = instance
    FlutterMethodChannel(name: "steady/barcode", binaryMessenger: registrar.messenger())
      .setMethodCallHandler { call, result in
        switch call.method {
        case "scan":
          Task { @MainActor in await instance.scan(result: result) }
        default:
          result(FlutterMethodNotImplemented)
        }
      }
  }

  /// The answer waiting on the scanner, if it's up.
  private var pending: FlutterResult?

  /// The scanner's navigation controller, while it's up.
  private weak var presented: UIViewController?

  private func scan(result: @escaping FlutterResult) async {
    guard pending == nil else {
      return result(
        FlutterError(code: "recognitionFailed", message: "Already scanning", details: nil))
    }
    guard DataScannerViewController.isSupported else {
      return result(
        FlutterError(code: "cameraUnavailable", message: "Can't scan here", details: nil))
    }
    guard await SteadyCamera.requestAccess() else {
      return result(
        FlutterError(code: "cameraDenied", message: "Camera access is off", details: nil))
    }
    guard DataScannerViewController.isAvailable,
      let presenter = SteadyCamera.topViewController()
    else {
      return result(
        FlutterError(code: "cameraUnavailable", message: "Scanner unavailable", details: nil))
    }
    let scanner = DataScannerViewController(
      recognizedDataTypes: [.barcode(symbologies: [.ean13, .upce])],
      qualityLevel: .balanced,
      recognizesMultipleItems: false,
      isHighFrameRateTrackingEnabled: false,
      isHighlightingEnabled: true)
    scanner.delegate = self
    scanner.navigationItem.title = "Scan a barcode"
    scanner.navigationItem.leftBarButtonItem = UIBarButtonItem(
      systemItem: .cancel,
      primaryAction: UIAction { [weak self] _ in self?.finish(["status": "cancelled"]) })
    let navigation = UINavigationController(rootViewController: scanner)
    navigation.modalPresentationStyle = .fullScreen
    pending = result
    presented = navigation
    presenter.present(navigation, animated: true) { [weak self] in
      do {
        try scanner.startScanning()
      } catch {
        self?.finish(
          FlutterError(
            code: "recognitionFailed", message: error.localizedDescription, details: nil))
      }
    }
  }

  // MARK: DataScannerViewControllerDelegate

  func dataScanner(
    _ dataScanner: DataScannerViewController,
    didAdd addedItems: [RecognizedItem],
    allItems: [RecognizedItem]
  ) {
    for item in addedItems {
      guard case .barcode(let barcode) = item, let code = barcode.payloadStringValue else {
        continue
      }
      UINotificationFeedbackGenerator().notificationOccurred(.success)
      let symbology = barcode.observation.symbology == .upce ? "upce" : "ean13"
      return finish(["status": "scanned", "code": code, "symbology": symbology])
    }
  }

  func dataScanner(
    _ dataScanner: DataScannerViewController,
    becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable
  ) {
    finish(
      FlutterError(
        code: "cameraUnavailable", message: error.localizedDescription, details: nil))
  }

  /// Stops the scanner, closes it, and answers Dart once.
  private func finish(_ answer: Any) {
    guard let result = pending else { return }
    pending = nil
    if let scanner = (presented as? UINavigationController)?
      .viewControllers.first as? DataScannerViewController
    {
      scanner.stopScanning()
    }
    presented?.dismiss(animated: true)
    presented = nil
    result(answer)
  }
}
