import Foundation

/// What the Lock Screen widget shows (#234): one day's food as Apple Health
/// had it when Steady last saved. Compiled into both Runner (which writes it)
/// and the SteadyFoodWidgets extension (which reads it).
///
/// A widget can't read Health while the phone is locked, so this small file
/// is the hand-off. It holds one day's totals and nothing else (no names, no
/// entries), lives in the app group container, is excluded from backup, is
/// never synced, and is replaced on every save and deleted by `clear`.
struct FoodWidgetSnapshot: Codable, Equatable {
  /// Local calendar day, `yyyy-MM-dd`.
  var day: String
  var kcal: Int
  var meals: Int
  var proteinGrams: Double?
  var carbsGrams: Double?
  var fatGrams: Double?
}

enum FoodWidgetStore {
  static let appGroup = "group.com.jmagic.steady"
  static let widgetKind = "SteadyFoodWidget"

  private static var fileURL: URL? {
    FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)?
      .appendingPathComponent("food_widget.json")
  }

  /// Today's key in the phone's calendar, the same form Dart writes.
  static func dayKey(_ date: Date = Date()) -> String {
    let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
    return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
  }

  static func read() -> FoodWidgetSnapshot? {
    guard let url = fileURL, let data = try? Data(contentsOf: url) else { return nil }
    return try? JSONDecoder().decode(FoodWidgetSnapshot.self, from: data)
  }

  static func write(_ snapshot: FoodWidgetSnapshot) throws {
    guard var url = fileURL else { throw CocoaError(.fileNoSuchFile) }
    try JSONEncoder().encode(snapshot).write(to: url, options: [.atomic, .completeFileProtection])
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try? url.setResourceValues(values)
  }

  static func clear() {
    if let url = fileURL { try? FileManager.default.removeItem(at: url) }
  }
}
