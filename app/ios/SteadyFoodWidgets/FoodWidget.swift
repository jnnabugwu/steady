import SwiftUI
import WidgetKit

/// Today's food on the Lock Screen (and the Home Screen), #234. Shows only
/// what Steady last saved to Apple Health for today: calories eaten, protein,
/// carbs and fat, and the meals. Never a target, "left" or a ring. A snapshot
/// from another day is never shown as today's.

private struct FoodEntry: TimelineEntry {
  let date: Date
  /// Today's numbers, or `nil` when there are none for today.
  let snapshot: FoodWidgetSnapshot?
}

private struct FoodProvider: TimelineProvider {
  func placeholder(in context: Context) -> FoodEntry {
    FoodEntry(
      date: Date(),
      snapshot: FoodWidgetSnapshot(
        day: FoodWidgetStore.dayKey(), kcal: 1240, meals: 3,
        proteinGrams: 62, carbsGrams: 148, fatGrams: 41))
  }

  func getSnapshot(in context: Context, completion: @escaping (FoodEntry) -> Void) {
    completion(context.isPreview ? placeholder(in: context) : entry())
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<FoodEntry>) -> Void) {
    // One entry now, and a reload at the next midnight so yesterday's numbers
    // never stay up as today's. Steady asks for a reload on every save.
    let midnight = Calendar.current.nextDate(
      after: Date(), matching: DateComponents(hour: 0, minute: 0),
      matchingPolicy: .nextTime) ?? Date().addingTimeInterval(3600)
    completion(Timeline(entries: [entry()], policy: .after(midnight)))
  }

  private func entry() -> FoodEntry {
    let stored = FoodWidgetStore.read()
    let today = stored.flatMap { $0.day == FoodWidgetStore.dayKey() ? $0 : nil }
    return FoodEntry(date: Date(), snapshot: today)
  }
}

private func calories(_ kcal: Int) -> String {
  kcal.formatted(.number.grouping(.automatic))
}

private func grams(_ value: Double?) -> String {
  value.map { "\(Int($0.rounded()))" } ?? "–"
}

private func spoken(_ s: FoodWidgetSnapshot) -> String {
  var parts = ["\(calories(s.kcal)) calories eaten today"]
  if let p = s.proteinGrams { parts.append("\(Int(p.rounded())) grams protein") }
  if let c = s.carbsGrams { parts.append("\(Int(c.rounded())) grams carbs") }
  if let f = s.fatGrams { parts.append("\(Int(f.rounded())) grams fat") }
  return parts.joined(separator: ", ")
}

private struct FoodWidgetView: View {
  @Environment(\.widgetFamily) private var family
  let entry: FoodEntry

  var body: some View {
    Group {
      switch family {
      case .accessoryInline: inline
      case .accessoryCircular: circular
      case .accessoryRectangular: rectangular
      default: home
      }
    }
    .containerBackground(for: .widget) { Color.clear }
    .widgetURL(URL(string: "steady://today"))
  }

  @ViewBuilder private var inline: some View {
    if let s = entry.snapshot {
      Text("\(calories(s.kcal)) cal eaten").privacySensitive()
    } else {
      Text("Steady")
    }
  }

  @ViewBuilder private var circular: some View {
    if let s = entry.snapshot {
      VStack(spacing: 0) {
        Text(calories(s.kcal)).font(.headline).minimumScaleFactor(0.5).privacySensitive()
        Text("cal").font(.caption2)
      }
    } else {
      Text("Steady").font(.caption2)
    }
  }

  @ViewBuilder private var rectangular: some View {
    if let s = entry.snapshot {
      VStack(alignment: .leading, spacing: 2) {
        Text("\(calories(s.kcal)) cal eaten").font(.headline).privacySensitive()
        Text("P \(grams(s.proteinGrams))  C \(grams(s.carbsGrams))  F \(grams(s.fatGrams)) g")
          .font(.caption).privacySensitive()
        Text("\(s.meals) \(s.meals == 1 ? "meal" : "meals") today").font(.caption2).foregroundStyle(.secondary)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(spoken(s))
    } else {
      empty
    }
  }

  @ViewBuilder private var home: some View {
    if let s = entry.snapshot {
      VStack(alignment: .leading, spacing: 6) {
        Text("Today").font(.caption).foregroundStyle(.secondary)
        Text(calories(s.kcal)).font(.system(size: 34, weight: .bold))
          .foregroundStyle(Color(red: 0xC9 / 255, green: 0xA2 / 255, blue: 0x7E / 255))
        Text("cal eaten").font(.caption).foregroundStyle(.secondary)
        Spacer(minLength: 0)
        Text("P \(grams(s.proteinGrams))  C \(grams(s.carbsGrams))  F \(grams(s.fatGrams)) g").font(.caption)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(spoken(s))
    } else {
      empty
    }
  }

  private var empty: some View {
    VStack(alignment: .leading, spacing: 2) {
      Text("Steady").font(.headline)
      Text("Nothing logged yet today").font(.caption).foregroundStyle(.secondary)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}

struct FoodWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: FoodWidgetStore.widgetKind, provider: FoodProvider()) { entry in
      FoodWidgetView(entry: entry)
    }
    .configurationDisplayName("Today's food")
    .description("Calories, protein, carbs and fat saved to Apple Health today.")
    .supportedFamilies([.accessoryRectangular, .accessoryInline, .accessoryCircular, .systemSmall])
  }
}
