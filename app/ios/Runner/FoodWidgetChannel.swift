import Flutter
import Foundation
import WidgetKit

/// Today's food for the Lock Screen widget (#234), iOS only: the
/// `steady/food_widget` platform channel. The Dart side is
/// `MethodChannelFoodWidget` in `features/food_log/food_log_data`; change
/// both together. The views are in `SteadyFoodWidgets/`.
///
/// Thin on purpose: it writes the day's totals to the app group file
/// (`FoodWidgetStore`) and asks WidgetKit to redraw. Which totals, and when,
/// are Dart's. Nothing is pushed from a server.
///
/// Methods:
/// - `save` with `{day, kcal, meals, protein?, carbs?, fat?}` writes the file
///   and reloads the widget's timelines, but only while the widget is on a
///   Lock Screen or Home Screen (otherwise it deletes the file).
/// - `clear` deletes the file and reloads them.
enum SteadyFoodWidget {
  static let channelName = "steady/food_widget"

  /// Registers the channel. Called once from `AppDelegate`.
  static func register(with registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "SteadyFoodWidget") else { return }
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "save":
        guard let args = call.arguments as? [String: Any],
          let day = args["day"] as? String, let kcal = args["kcal"] as? Int,
          let meals = args["meals"] as? Int
        else {
          result(FlutterError(code: "bad_arguments", message: "day, kcal and meals are needed", details: nil))
          return
        }
        let snapshot = FoodWidgetSnapshot(
          day: day, kcal: kcal, meals: meals,
          proteinGrams: (args["protein"] as? NSNumber)?.doubleValue,
          carbsGrams: (args["carbs"] as? NSNumber)?.doubleValue,
          fatGrams: (args["fat"] as? NSNumber)?.doubleValue)
        // Only while the widget is on a Lock Screen or Home Screen: for
        // someone who never added it, nothing is written at all.
        WidgetCenter.shared.getCurrentConfigurations { configurations in
          let installed = (try? configurations.get())?.contains { $0.kind == FoodWidgetStore.widgetKind } ?? false
          DispatchQueue.main.async {
            guard installed else {
              FoodWidgetStore.clear()
              result(nil)
              return
            }
            do {
              try FoodWidgetStore.write(snapshot)
              WidgetCenter.shared.reloadTimelines(ofKind: FoodWidgetStore.widgetKind)
              result(nil)
            } catch {
              result(FlutterError(code: "write", message: error.localizedDescription, details: nil))
            }
          }
        }
      case "clear":
        FoodWidgetStore.clear()
        WidgetCenter.shared.reloadTimelines(ofKind: FoodWidgetStore.widgetKind)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
