import Flutter
import HealthKit

/// The `steady/healthkit` platform channel (#74), iOS only. The Dart side is
/// `MethodChannelHealthKitRepository` in `features/health_sync/health_sync_data`
/// (contract: `HealthKitChannel` in `health_kit_wire.dart`); change both
/// together. There is no macOS twin on purpose: the iPhone is the only
/// HealthKit reader, and the Mac has no Health data. The Dart side shows
/// these values live and never stores them in the iCloud-synced store (App
/// Store guideline 5.1.3(ii)).
///
/// Steady asks to read step count, active energy, basal energy, body mass
/// (weight, #128), dietary energy (calories eaten, logged by apps like
/// Cal AI, #138) and workouts (#290, read only: Steady never writes one). It writes two things (#199): body mass, a weight the
/// person enters on Steady's Log weight screen, and food the person saves in
/// Steady (dietary energy, plus protein, carbohydrates and fat when the entry
/// has them). Writing is asked for separately, on the first save of each
/// (`requestWeightWriteAccess`, `requestFoodWriteAccess`), never at launch;
/// `requestAuthorization` still asks to read only. Nothing is written
/// except by `saveWeight` and `saveFoodEntries`.
///
/// Methods:
/// - `isAvailable` returns `HKHealthStore.isHealthDataAvailable()`.
/// - `authorizationStatus` returns `unavailable`, `notDetermined` (the
///   permission sheet hasn't been shown for every type yet) or `requested`
///   (it has). HealthKit never tells an app whether *read* access was granted,
///   so there is no "allowed" or "denied" answer to give.
/// - `requestAuthorization` shows the read-permission sheet if needed and
///   returns `nil` once it's dismissed (or at once, if it was shown before).
/// - `requestWorkoutAccess` shows the sheet for reading workouts alone, if
///   iOS hasn't shown it for them. Returns `nil`. (`authorizationStatus`
///   deliberately doesn't count workouts, so it stays `requested` for people
///   who answered before workouts were read.)
/// - `workoutsBetween({start, end})`, epoch milliseconds, returns one
///   `{type, start, end, durationSeconds, activeKcal?, source?}` map per
///   `HKWorkout` that started in the range, oldest first. `type` is Steady's
///   stable code (`workoutCode`); an unmapped type is `other`, never
///   dropped. `activeKcal` and `source` are absent when not recorded.
/// - `dailyTotals({start, end})`, both `yyyy-MM-dd`, inclusive, returns one
///   `{date, steps, activeKcal, basalKcal, weightKg, eatenKcalSteady,
///   eatenKcalOther, proteinGSteady, proteinGOther, carbsGSteady,
///   carbsGOther, fatGSteady, fatGOther}` map per **local calendar day**. Sums come from an `HKStatisticsCollectionQuery`
///   (`.cumulativeSum`, anchored at local midnight, one-day interval), so
///   Health's own de-duplication across iPhone and Watch applies, the same
///   numbers the Health app shows. A type with no samples that day is `nil`,
///   never 0. kcal and steps are rounded to whole numbers. `weightKg` is the
///   day's most recent body mass reading (`.discreteMostRecent`), not a sum,
///   unrounded. What was eaten (dietary energy in kcal, rounded; protein,
///   carbohydrates and fat in grams, unrounded) is split by source:
///   `*Steady` sums the samples Steady wrote (`HKSource.default()`),
///   `*Other` every other source (found with an `HKSourceQuery`), merged
///   the way the Health app merges them. Steady's own samples are readable
///   once it may write them, even without read access.
///   A weight or food query before that type's permission sheet was shown
///   is `nil` rather than an error, so people who connected Health before
///   Steady read those types keep their steps until they're asked about
///   them.
/// - `dailyHistory({kind, start?, end})`, `kind` one of `steps`, `burned`
///   and `eaten`, returns `dailyTotals`' maps with only that kind's keys,
///   for the days that have a value, oldest first. No `start` means from
///   the first sample Health has. Empty before the permission sheet was
///   shown.
/// - `weighIns` returns one `{date, weightKg}` map per local calendar day
///   with a body mass sample, over all of Health, oldest first: the day's
///   latest reading, in kilograms, as in `dailyTotals`. Empty before the
///   permission sheet was shown.
/// - `preferredWeightUnit` returns `kg`, `lb` or `st`: the unit the Health
///   app shows weight in. Anything else is `kg`.
/// - `weightWriteStatus` returns `unavailable`, `notDetermined`, `allowed`
///   or `denied`: `authorizationStatus(for:)` on body mass, which (unlike
///   reading) HealthKit does answer.
/// - `requestWeightWriteAccess` shows the sheet asking to write body mass,
///   and to read body mass so the saved weight shows in Steady, if needed;
///   never the other types (only `requestAuthorization` asks for those).
///   Returns `nil`.
/// - `saveWeight({kg, at})`, `at` in epoch milliseconds, saves one body mass
///   sample at that instant, with `HKMetadataKeyWasUserEntered`, and
///   returns `nil`. Code `writeDenied` when writing body mass isn't
///   allowed, `saveFailed` when Health refused.
/// - `foodWriteStatus` returns `unavailable`, `notDetermined` (any of the
///   four food types not asked about yet), `allowed` (dietary energy may be
///   written; each macro is written only where it's allowed too) or
///   `denied` (dietary energy may not).
/// - `requestFoodWriteAccess` shows the sheet asking to write, and read,
///   dietary energy, protein, carbohydrates and fat together, if needed.
///   Returns `nil`.
/// - `saveFoodEntries({entries})` saves each entry
///   (`{entryId, mealId, kcal, at, name?, amount?, proteinG?, carbsG?,
///   fatG?, estimated, mealName?, mealTemplateId?}`, `at` in epoch milliseconds) as a dietary energy
///   sample plus one sample per macro it has, all at `at`, with
///   `HKMetadataKeyFoodType` (the name), `SteadyEntryId`, `SteadyMealId`,
///   `SteadyRevision` (new for each save), `SteadyAmount`,
///   `HKMetadataKeyWasUserEntered`, for an estimate `SteadyEstimated`, and for a food
///   logged from a saved meal `SteadyMealName` and `SteadyMealTemplateId`. Checked again here: kcal 1–5,000, grams 0–1,000, a
///   time from the start of yesterday to now. An entry id already in Health
///   is replaced: the new samples are saved, then the old ones deleted
///   (of the types Steady may still write; one of a macro turned off since
///   stays in Health, and isn't read back with the entry).
///   Code `writeDenied`, `saveFailed` or `deleteFailed`.
/// - `deleteFoodEntries({entryIds})` deletes Steady's samples carrying
///   those entry ids, of every type Steady may still write (HealthKit
///   won't delete a type it may not; the Health app can). Code
///   `writeDenied` or `deleteFailed`.
/// - `steadyFoodEntries({date})`, `yyyy-MM-dd`, returns the entries Steady
///   wrote that local day, in `saveFoodEntries`' shape, oldest first. An
///   entry whose dietary energy sample is gone is left out.
/// - `steadyFoodEntriesBetween({start, end})`, `yyyy-MM-dd` local days,
///   inclusive: the same, for every day in the range, in one query per
///   type (the + sheet's recent foods, #237).
/// - `hasSteadyFoodEntries` returns whether Health holds any dietary energy
///   sample Steady wrote (by source) with an entry id, on any day: one
///   sample at most is read. `false` before food was ever asked about.
///
/// Errors are `FlutterError`s: code `unavailable` when Health isn't
/// available on this device, `authorizationNotDetermined` when `dailyTotals`
/// runs before the permission sheet was ever shown.
enum SteadyHealthKitChannel {
  /// Registers the channel. Called once from `AppDelegate`, next to the
  /// other runner-adjacent channels.
  static func register(with registry: FlutterPluginRegistry) {
    guard let registrar = registry.registrar(forPlugin: "SteadyHealthKitChannel") else {
      return
    }
    let channel = FlutterMethodChannel(
      name: "steady/healthkit", binaryMessenger: registrar.messenger())
    let handler = HealthKitHandler()
    channel.setMethodCallHandler { call, result in
      handler.handle(call, result: result)
    }
  }
}

private final class HealthKitHandler {
  private lazy var store = HKHealthStore()

  private static let stepCount = HKQuantityType(.stepCount)
  private static let activeEnergy = HKQuantityType(.activeEnergyBurned)
  private static let basalEnergy = HKQuantityType(.basalEnergyBurned)
  private static let bodyMass = HKQuantityType(.bodyMass)
  private static let dietaryEnergy = HKQuantityType(.dietaryEnergyConsumed)
  private static let protein = HKQuantityType(.dietaryProtein)
  private static let carbs = HKQuantityType(.dietaryCarbohydrates)
  private static let fat = HKQuantityType(.dietaryFatTotal)

  private static let workoutType = HKObjectType.workoutType()

  /// What `requestAuthorization` asks to read: the five daily types and
  /// workouts (#290).
  private static let readTypes: Set<HKObjectType> = [
    stepCount, activeEnergy, basalEnergy, bodyMass, dietaryEnergy, workoutType,
  ]

  /// What `authorizationStatus` checks: the five types from before workouts,
  /// so someone who already answered the sheet isn't shown "Connect Apple
  /// Health" again for the new type. Workouts are asked for on their own
  /// (`requestWorkoutAccess`), from the screen that needs them.
  private static let statusTypes: Set<HKObjectType> = [
    stepCount, activeEnergy, basalEnergy, bodyMass, dietaryEnergy,
  ]

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "isAvailable":
      result(HKHealthStore.isHealthDataAvailable())
    case "authorizationStatus":
      authorizationStatus(result)
    case "requestAuthorization":
      requestAuthorization(result)
    case "requestWorkoutAccess":
      requestWorkoutAccess(result)
    case "workoutsBetween":
      workoutsBetween(call.arguments, result)
    case "dailyTotals":
      dailyTotals(call.arguments, result)
    case "dailyHistory":
      dailyHistory(call.arguments, result)
    case "weighIns":
      weighIns(result)
    case "preferredWeightUnit":
      preferredWeightUnit(result)
    case "weightWriteStatus":
      weightWriteStatus(result)
    case "requestWeightWriteAccess":
      requestWeightWriteAccess(result)
    case "saveWeight":
      saveWeight(call.arguments, result)
    case "foodWriteStatus":
      foodWriteStatus(result)
    case "requestFoodWriteAccess":
      requestFoodWriteAccess(result)
    case "saveFoodEntries":
      saveFoodEntries(call.arguments, result)
    case "deleteFoodEntries":
      deleteFoodEntries(call.arguments, result)
    case "steadyFoodEntries":
      steadyFoodEntries(call.arguments, result)
    case "steadyFoodEntriesBetween":
      steadyFoodEntriesBetween(call.arguments, result)
    case "hasSteadyFoodEntries":
      hasSteadyFoodEntries(result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private static var unavailableError: FlutterError {
    FlutterError(
      code: "unavailable", message: "Apple Health is not available on this device", details: nil)
  }

  private func authorizationStatus(_ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result("unavailable")
      return
    }
    store.getRequestStatusForAuthorization(toShare: [], read: Self.statusTypes) { status, error in
      DispatchQueue.main.async {
        if let error = error {
          result(
            FlutterError(
              code: "authorizationStatusFailed", message: error.localizedDescription,
              details: nil))
          return
        }
        switch status {
        case .unnecessary: result("requested")
        // `.shouldRequest`, `.unknown` and anything newer: asking again is
        // harmless, iOS shows the sheet at most once per type.
        default: result("notDetermined")
        }
      }
    }
  }

  private func requestAuthorization(_ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result(Self.unavailableError)
      return
    }
    store.requestAuthorization(toShare: [], read: Self.readTypes) { _, error in
      DispatchQueue.main.async {
        if let error = error {
          result(
            FlutterError(
              code: "authorizationFailed", message: error.localizedDescription, details: nil))
          return
        }
        // `success` only says the request completed, not what the user
        // chose, so there's nothing more to report.
        result(nil)
      }
    }
  }

  /// Shows the sheet for reading workouts alone, if iOS hasn't shown it for
  /// them. Never writes (`toShare: []`).
  private func requestWorkoutAccess(_ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result(Self.unavailableError)
      return
    }
    store.requestAuthorization(toShare: [], read: [Self.workoutType]) { _, error in
      DispatchQueue.main.async {
        if let error = error {
          result(
            FlutterError(
              code: "authorizationFailed", message: error.localizedDescription, details: nil))
          return
        }
        result(nil)
      }
    }
  }

  /// Steady's stable code for a workout type. Only the types people commonly
  /// plan are named; every other type, including ones Apple adds later, is
  /// `other`, never dropped. A code never changes meaning once shipped.
  private static func workoutCode(_ type: HKWorkoutActivityType) -> String {
    switch type {
    case .running: return "running"
    case .walking: return "walking"
    case .hiking: return "hiking"
    case .cycling: return "cycling"
    case .swimming: return "swimming"
    case .traditionalStrengthTraining: return "traditionalStrengthTraining"
    case .functionalStrengthTraining: return "functionalStrengthTraining"
    case .coreTraining: return "coreTraining"
    case .highIntensityIntervalTraining: return "highIntensityIntervalTraining"
    case .crossTraining: return "crossTraining"
    case .mixedCardio: return "mixedCardio"
    case .yoga: return "yoga"
    case .pilates: return "pilates"
    case .barre: return "barre"
    case .flexibility: return "flexibility"
    case .elliptical: return "elliptical"
    case .rowing: return "rowing"
    case .stairClimbing: return "stairClimbing"
    case .dance: return "dance"
    case .tennis: return "tennis"
    case .pickleball: return "pickleball"
    case .badminton: return "badminton"
    case .tableTennis: return "tableTennis"
    case .soccer: return "soccer"
    case .basketball: return "basketball"
    case .volleyball: return "volleyball"
    case .golf: return "golf"
    case .boxing: return "boxing"
    case .kickboxing: return "kickboxing"
    case .martialArts: return "martialArts"
    case .climbing: return "climbing"
    default: return "other"
    }
  }

  /// `workoutsBetween({start, end})`, epoch milliseconds: every workout that
  /// started from `start` up to `end`, oldest first, as `{type, start, end,
  /// durationSeconds, activeKcal?, source?}`. Read live, nothing kept.
  private func workoutsBetween(_ arguments: Any?, _ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result(Self.unavailableError)
      return
    }
    guard let args = arguments as? [String: Any],
      let startMs = (args["start"] as? NSNumber)?.doubleValue,
      let endMs = (args["end"] as? NSNumber)?.doubleValue,
      startMs <= endMs
    else {
      result(
        FlutterError(
          code: "invalidArguments",
          message: "Expected {start, end} in epoch milliseconds, start not after end",
          details: nil))
      return
    }
    let predicate = HKQuery.predicateForSamples(
      withStart: Date(timeIntervalSince1970: startMs / 1000),
      end: Date(timeIntervalSince1970: endMs / 1000), options: .strictStartDate)
    let query = HKSampleQuery(
      sampleType: Self.workoutType, predicate: predicate, limit: HKObjectQueryNoLimit,
      sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)]
    ) { _, samples, error in
      DispatchQueue.main.async {
        if let error = error {
          // No access reads as empty, like the other types (HealthKit never
          // says whether read access was granted).
          if Self.isEmptyResult(error, notDeterminedIsEmpty: true) {
            result([[String: Any]]())
            return
          }
          result(
            FlutterError(code: "queryFailed", message: error.localizedDescription, details: nil))
          return
        }
        let rows: [[String: Any]] = (samples ?? []).compactMap { sample in
          guard let workout = sample as? HKWorkout else { return nil }
          var row: [String: Any] = [
            "type": Self.workoutCode(workout.workoutActivityType),
            "start": Int(workout.startDate.timeIntervalSince1970 * 1000),
            "end": Int(workout.endDate.timeIntervalSince1970 * 1000),
            "durationSeconds": Int(workout.duration.rounded()),
          ]
          if let kcal = workout.statistics(for: HKQuantityType(.activeEnergyBurned))?
            .sumQuantity()?.doubleValue(for: .kilocalorie())
          {
            row["activeKcal"] = Int(kcal.rounded())
          }
          let name = workout.sourceRevision.source.name
          if !name.isEmpty { row["source"] = name }
          return row
        }
        result(rows)
      }
    }
    store.execute(query)
  }

  private func preferredWeightUnit(_ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result(Self.unavailableError)
      return
    }
    store.preferredUnits(for: [Self.bodyMass]) { units, error in
      DispatchQueue.main.async {
        if let error = error {
          let notDetermined =
            (error as? HKError)?.code == .errorAuthorizationNotDetermined
          result(
            FlutterError(
              code: notDetermined ? "authorizationNotDetermined" : "queryFailed",
              message: error.localizedDescription, details: nil))
          return
        }
        let unit = units[Self.bodyMass]
        if unit == HKUnit.pound() {
          result("lb")
        } else if unit == HKUnit.stone() {
          result("st")
        } else {
          result("kg")
        }
      }
    }
  }

  // MARK: - Writing weight

  private static let writeTypes: Set<HKSampleType> = [bodyMass]

  private static var writeDeniedError: FlutterError {
    FlutterError(
      code: "writeDenied", message: "Steady is not allowed to write weight to Apple Health",
      details: nil)
  }

  private func weightWriteStatus(_ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result("unavailable")
      return
    }
    switch store.authorizationStatus(for: Self.bodyMass) {
    case .sharingAuthorized: result("allowed")
    case .sharingDenied: result("denied")
    default: result("notDetermined")
    }
  }

  private func requestWeightWriteAccess(_ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result(Self.unavailableError)
      return
    }
    // Reading body mass too, so a weight saved here shows on Today even for
    // someone who never connected Health; the other types stay with
    // `requestAuthorization`, asked from a screen that says why.
    store.requestAuthorization(toShare: Self.writeTypes, read: [Self.bodyMass]) { _, error in
      DispatchQueue.main.async {
        if let error = error {
          result(
            FlutterError(
              code: "authorizationFailed", message: error.localizedDescription, details: nil))
          return
        }
        result(nil)
      }
    }
  }

  private func saveWeight(_ arguments: Any?, _ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result(Self.unavailableError)
      return
    }
    guard
      let args = arguments as? [String: Any],
      let kg = (args["kg"] as? NSNumber)?.doubleValue,
      let atMillis = (args["at"] as? NSNumber)?.doubleValue,
      kg.isFinite, kg > 0, kg < 1000
    else {
      result(
        FlutterError(
          code: "invalidArguments", message: "Expected {kg, at} with 0 < kg < 1000",
          details: nil))
      return
    }
    guard store.authorizationStatus(for: Self.bodyMass) == .sharingAuthorized else {
      result(Self.writeDeniedError)
      return
    }
    let at = Date(timeIntervalSince1970: atMillis / 1000)
    let sample = HKQuantitySample(
      type: Self.bodyMass,
      quantity: HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: kg),
      start: at, end: at,
      metadata: [HKMetadataKeyWasUserEntered: true])
    store.save(sample) { _, error in
      DispatchQueue.main.async {
        if let error = error {
          let denied = (error as? HKError)?.code == .errorAuthorizationDenied
          result(
            denied
              ? Self.writeDeniedError
              : FlutterError(
                code: "saveFailed", message: error.localizedDescription, details: nil))
          return
        }
        result(nil)
      }
    }
  }

  // MARK: - Writing food (#199)

  /// Dietary energy first: every entry has one, and its macros only when
  /// given.
  private static let foodTypes: [HKQuantityType] = [dietaryEnergy, protein, carbs, fat]

  /// Steady's own metadata keys on every food sample it writes.
  private enum FoodKey {
    static let entryId = "SteadyEntryId"
    static let mealId = "SteadyMealId"
    /// One per entry per save, on its energy and macro samples alike, so
    /// read-back joins an entry's macros from the same save only.
    static let revision = "SteadyRevision"
    static let amount = "SteadyAmount"
    static let estimated = "SteadyEstimated"
    /// The saved meal's name when it was logged, and its id (My meals).
    /// Absent on any food that isn't from a meal.
    static let mealName = "SteadyMealName"
    static let mealTemplateId = "SteadyMealTemplateId"
  }

  private static var foodWriteDeniedError: FlutterError {
    FlutterError(
      code: "writeDenied", message: "Steady is not allowed to write food to Apple Health",
      details: nil)
  }

  private func foodWriteStatus(_ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result("unavailable")
      return
    }
    let statuses = Self.foodTypes.map { store.authorizationStatus(for: $0) }
    if statuses.contains(.notDetermined) {
      result("notDetermined")
    } else {
      result(statuses[0] == .sharingAuthorized ? "allowed" : "denied")
    }
  }

  private func requestFoodWriteAccess(_ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result(Self.unavailableError)
      return
    }
    // Reading the same four too, so saved food (and, for macros, other
    // apps') shows in Steady; the read sheet for everything else stays with
    // `requestAuthorization`.
    let share = Set(Self.foodTypes.map { $0 as HKSampleType })
    let read = Set(Self.foodTypes.map { $0 as HKObjectType })
    store.requestAuthorization(toShare: share, read: read) { _, error in
      DispatchQueue.main.async {
        if let error = error {
          result(
            FlutterError(
              code: "authorizationFailed", message: error.localizedDescription, details: nil))
          return
        }
        result(nil)
      }
    }
  }

  private struct FoodEntry {
    let entryId: String
    let mealId: String
    let kcal: Double
    let at: Date
    let name: String?
    let amount: String?
    let grams: [(HKQuantityType, Double)]
    let estimated: Bool
    let mealName: String?
    let mealTemplateId: String?
  }

  /// Parses and checks `saveFoodEntries`' entries, or `nil` if any is
  /// malformed or out of range (the Dart side checks the same first).
  private static func foodEntries(from arguments: Any?) -> [FoodEntry]? {
    guard let args = arguments as? [String: Any], let rows = args["entries"] as? [Any],
      !rows.isEmpty
    else { return nil }
    var calendar = Calendar.current
    calendar.timeZone = TimeZone.current
    let now = Date()
    guard
      let earliest = calendar.date(
        byAdding: .day, value: -1, to: calendar.startOfDay(for: now))
    else { return nil }
    var ids = Set<String>()
    var entries: [FoodEntry] = []
    for row in rows {
      guard let map = row as? [String: Any],
        let entryId = map["entryId"] as? String, !entryId.isEmpty, ids.insert(entryId).inserted,
        let mealId = map["mealId"] as? String, !mealId.isEmpty,
        let kcal = (map["kcal"] as? NSNumber)?.doubleValue, kcal >= 1, kcal <= 5000,
        let atMillis = (map["at"] as? NSNumber)?.doubleValue, atMillis.isFinite
      else { return nil }
      let at = Date(timeIntervalSince1970: atMillis / 1000)
      guard at >= earliest, at <= now else { return nil }
      // A meal's name and template id, when given: not blank, at most 60
      // characters (the Dart side checks the same first).
      var mealText: [String?] = []
      for key in ["mealName", "mealTemplateId"] {
        guard let raw = map[key], !(raw is NSNull) else {
          mealText.append(nil)
          continue
        }
        guard let text = (raw as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
          !text.isEmpty, text.unicodeScalars.count <= 60
        else { return nil }
        mealText.append(text)
      }
      var grams: [(HKQuantityType, Double)] = []
      for (key, type) in [("proteinG", protein), ("carbsG", carbs), ("fatG", fat)] {
        guard let raw = map[key], !(raw is NSNull) else { continue }
        guard let value = (raw as? NSNumber)?.doubleValue, value.isFinite, value >= 0,
          value <= 1000
        else { return nil }
        grams.append((type, value))
      }
      entries.append(
        FoodEntry(
          entryId: entryId, mealId: mealId, kcal: kcal, at: at,
          name: map["name"] as? String, amount: map["amount"] as? String, grams: grams,
          estimated: (map["estimated"] as? Bool) ?? false,
          mealName: mealText[0], mealTemplateId: mealText[1]))
    }
    return entries
  }

  private func saveFoodEntries(_ arguments: Any?, _ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result(Self.unavailableError)
      return
    }
    guard let entries = Self.foodEntries(from: arguments) else {
      result(
        FlutterError(
          code: "invalidArguments",
          message:
            "Expected entries with 1–5,000 kcal, 0–1,000 g, a time from yesterday to now "
            + "and unique ids",
          details: nil))
      return
    }
    guard store.authorizationStatus(for: Self.dietaryEnergy) == .sharingAuthorized else {
      result(Self.foodWriteDeniedError)
      return
    }
    var samples: [HKQuantitySample] = []
    for entry in entries {
      var metadata: [String: Any] = [
        HKMetadataKeyWasUserEntered: true,
        FoodKey.entryId: entry.entryId,
        FoodKey.mealId: entry.mealId,
        FoodKey.revision: UUID().uuidString,
      ]
      if let name = entry.name, !name.isEmpty { metadata[HKMetadataKeyFoodType] = name }
      if let amount = entry.amount, !amount.isEmpty { metadata[FoodKey.amount] = amount }
      if entry.estimated { metadata[FoodKey.estimated] = true }
      if let mealName = entry.mealName { metadata[FoodKey.mealName] = mealName }
      if let templateId = entry.mealTemplateId { metadata[FoodKey.mealTemplateId] = templateId }
      samples.append(
        HKQuantitySample(
          type: Self.dietaryEnergy,
          quantity: HKQuantity(unit: .kilocalorie(), doubleValue: entry.kcal),
          start: entry.at, end: entry.at, metadata: metadata))
      // A macro the person turned off on the sheet is left out, as they
      // chose; dietary energy is the entry.
      for (type, value) in entry.grams
      where store.authorizationStatus(for: type) == .sharingAuthorized {
        samples.append(
          HKQuantitySample(
            type: type, quantity: HKQuantity(unit: .gram(), doubleValue: value),
            start: entry.at, end: entry.at, metadata: metadata))
      }
    }

    // An entry id already in Health is an edit: save the new samples first,
    // then delete the old ones, so a failure never loses the entry.
    steadyFoodSamples(predicate: Self.entryIdPredicate(entries.map { $0.entryId })) {
      [weak self] existing, error in
      guard let self = self else { return }
      if let error = error {
        DispatchQueue.main.async {
          result(
            FlutterError(
              code: "saveFailed", message: error.localizedDescription, details: nil))
        }
        return
      }
      self.store.save(samples) { _, error in
        if let error = error {
          DispatchQueue.main.async { result(Self.writeError(error, code: "saveFailed")) }
          return
        }
        // Only types Steady may still write can be deleted (as in
        // `deleteFoodEntries`); an old sample of a macro turned off since
        // stays, and the Health app can delete it.
        let old = existing.filter {
          self.store.authorizationStatus(for: $0.sampleType) == .sharingAuthorized
        }
        guard !old.isEmpty else {
          DispatchQueue.main.async { result(nil) }
          return
        }
        self.store.delete(old) { _, error in
          DispatchQueue.main.async {
            guard let error = error else {
              result(nil)
              return
            }
            result(
              FlutterError(
                code: "deleteFailed",
                message:
                  "The food was saved, but its earlier version couldn't be removed from Apple "
                  + "Health: \(error.localizedDescription)",
                details: nil))
          }
        }
      }
    }
  }

  private func deleteFoodEntries(_ arguments: Any?, _ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result(Self.unavailableError)
      return
    }
    guard let args = arguments as? [String: Any], let ids = args["entryIds"] as? [String]
    else {
      result(
        FlutterError(code: "invalidArguments", message: "Expected {entryIds}", details: nil))
      return
    }
    guard !ids.isEmpty else {
      result(nil)
      return
    }
    guard store.authorizationStatus(for: Self.dietaryEnergy) == .sharingAuthorized else {
      result(Self.foodWriteDeniedError)
      return
    }
    steadyFoodSamples(predicate: Self.entryIdPredicate(ids)) { [weak self] samples, error in
      guard let self = self else { return }
      if let error = error {
        DispatchQueue.main.async {
          result(
            FlutterError(
              code: "deleteFailed", message: error.localizedDescription, details: nil))
        }
        return
      }
      // Only types Steady may still write can be deleted; a macro turned
      // off since stays (the Health app can delete it).
      let deletable = samples.filter {
        self.store.authorizationStatus(for: $0.sampleType) == .sharingAuthorized
      }
      guard !deletable.isEmpty else {
        DispatchQueue.main.async { result(nil) }
        return
      }
      self.store.delete(deletable) { _, error in
        DispatchQueue.main.async {
          if let error = error {
            result(Self.writeError(error, code: "deleteFailed"))
          } else {
            result(nil)
          }
        }
      }
    }
  }

  private func steadyFoodEntries(_ arguments: Any?, _ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result(Self.unavailableError)
      return
    }
    let formatter = Self.dayFormatter()
    var calendar = Calendar.current
    calendar.timeZone = TimeZone.current
    guard let args = arguments as? [String: Any], let dateString = args["date"] as? String,
      let date = formatter.date(from: dateString),
      let end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: date))
    else {
      result(
        FlutterError(
          code: "invalidArguments", message: "Expected {date} as yyyy-MM-dd", details: nil))
      return
    }
    readSteadyFoodEntries(from: calendar.startOfDay(for: date), to: end, result)
  }

  private func steadyFoodEntriesBetween(_ arguments: Any?, _ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result(Self.unavailableError)
      return
    }
    let formatter = Self.dayFormatter()
    var calendar = Calendar.current
    calendar.timeZone = TimeZone.current
    guard let args = arguments as? [String: Any],
      let startString = args["start"] as? String,
      let endString = args["end"] as? String,
      let first = formatter.date(from: startString),
      let last = formatter.date(from: endString),
      first <= last,
      let end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: last))
    else {
      result(
        FlutterError(
          code: "invalidArguments",
          message: "Expected {start, end} as yyyy-MM-dd, start not after end", details: nil))
      return
    }
    readSteadyFoodEntries(from: calendar.startOfDay(for: first), to: end, result)
  }

  /// Answers [result] with the entries Steady wrote from [start] up to (not
  /// including) [end], in `saveFoodEntries`' shape, oldest first.
  private func readSteadyFoodEntries(
    from start: Date, to end: Date, _ result: @escaping FlutterResult
  ) {
    let range = HKQuery.predicateForSamples(
      withStart: start, end: end, options: .strictStartDate)
    let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
      range, HKQuery.predicateForObjects(withMetadataKey: FoodKey.entryId),
    ])
    steadyFoodSamples(predicate: predicate) { samples, error in
      DispatchQueue.main.async {
        if let error = error {
          result(
            FlutterError(
              code: "queryFailed", message: error.localizedDescription, details: nil))
          return
        }
        result(Self.foodEntryRows(samples))
      }
    }
  }

  private func hasSteadyFoodEntries(_ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result(Self.unavailableError)
      return
    }
    let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
      HKQuery.predicateForObjects(withMetadataKey: FoodKey.entryId),
      HKQuery.predicateForObjects(from: HKSource.default()),
    ])
    let query = HKSampleQuery(
      sampleType: Self.dietaryEnergy, predicate: predicate, limit: 1, sortDescriptors: nil
    ) { _, samples, error in
      DispatchQueue.main.async {
        if let error = error {
          if Self.isEmptyResult(error, notDeterminedIsEmpty: true) {
            result(false)
          } else {
            result(
              FlutterError(
                code: "queryFailed", message: error.localizedDescription, details: nil))
          }
          return
        }
        result(!(samples ?? []).isEmpty)
      }
    }
    store.execute(query)
  }

  /// One wire map per entry in [samples], keyed by its dietary energy
  /// sample; macros join it by entry id and revision, so a macro left from
  /// an earlier save (one Steady may no longer write, so couldn't delete)
  /// never shows with an edited entry. Oldest first.
  private static func foodEntryRows(_ samples: [HKQuantitySample]) -> [[String: Any]] {
    func key(_ id: String, _ sample: HKQuantitySample) -> String {
      "\(id)\u{0}\(sample.metadata?[FoodKey.revision] as? String ?? "")"
    }
    var macros: [String: [String: Double]] = [:]
    var energy: [(String, HKQuantitySample)] = []
    for sample in samples {
      guard let id = sample.metadata?[FoodKey.entryId] as? String else { continue }
      let grams = { sample.quantity.doubleValue(for: .gram()) }
      switch sample.quantityType {
      case dietaryEnergy: energy.append((id, sample))
      case protein: macros[key(id, sample), default: [:]]["proteinG"] = grams()
      case carbs: macros[key(id, sample), default: [:]]["carbsG"] = grams()
      case fat: macros[key(id, sample), default: [:]]["fatG"] = grams()
      default: break
      }
    }
    energy.sort { a, b in
      a.1.startDate == b.1.startDate ? a.0 < b.0 : a.1.startDate < b.1.startDate
    }
    return energy.map { id, sample in
      let metadata = sample.metadata ?? [:]
      let own = macros[key(id, sample)]
      return [
        "entryId": id,
        "mealId": metadata[FoodKey.mealId] as? String ?? id,
        "kcal": Int(sample.quantity.doubleValue(for: .kilocalorie()).rounded()),
        "at": Int((sample.startDate.timeIntervalSince1970 * 1000).rounded()),
        "name": metadata[HKMetadataKeyFoodType] as? String ?? NSNull(),
        "amount": metadata[FoodKey.amount] as? String ?? NSNull(),
        "proteinG": own?["proteinG"] ?? NSNull(),
        "carbsG": own?["carbsG"] ?? NSNull(),
        "fatG": own?["fatG"] ?? NSNull(),
        "estimated": (metadata[FoodKey.estimated] as? NSNumber)?.boolValue ?? false,
        "mealName": metadata[FoodKey.mealName] as? String ?? NSNull(),
        "mealTemplateId": metadata[FoodKey.mealTemplateId] as? String ?? NSNull(),
      ]
    }
  }

  private static func entryIdPredicate(_ ids: [String]) -> NSPredicate {
    HKQuery.predicateForObjects(withMetadataKey: FoodKey.entryId, allowedValues: ids)
  }

  /// `writeDenied` for an authorization error, else [code].
  private static func writeError(_ error: Error, code: String) -> FlutterError {
    if (error as? HKError)?.code == .errorAuthorizationDenied { return foodWriteDeniedError }
    return FlutterError(code: code, message: error.localizedDescription, details: nil)
  }

  /// The food samples (all four types) Steady wrote that match [predicate],
  /// read by source. A type not asked about yet has none, not an error.
  /// Calls [completion] on a background queue.
  private func steadyFoodSamples(
    predicate: NSPredicate,
    completion: @escaping ([HKQuantitySample], Error?) -> Void
  ) {
    let own = NSCompoundPredicate(andPredicateWithSubpredicates: [
      predicate, HKQuery.predicateForObjects(from: HKSource.default()),
    ])
    let group = DispatchGroup()
    let lock = NSLock()
    var found: [HKQuantitySample] = []
    var firstError: Error?
    for type in Self.foodTypes {
      group.enter()
      let query = HKSampleQuery(
        sampleType: type, predicate: own, limit: HKObjectQueryNoLimit, sortDescriptors: nil
      ) { _, samples, error in
        lock.lock()
        if let error = error {
          if !Self.isEmptyResult(error, notDeterminedIsEmpty: true), firstError == nil {
            firstError = error
          }
        } else {
          found.append(contentsOf: (samples ?? []).compactMap { $0 as? HKQuantitySample })
        }
        lock.unlock()
        group.leave()
      }
      store.execute(query)
    }
    group.notify(queue: .global(qos: .userInitiated)) {
      completion(found, firstError)
    }
  }

  // MARK: - dailyHistory

  /// One metric over a year or all of Health: `dailyTotals` over that long
  /// would read every type for every day.
  private func dailyHistory(_ arguments: Any?, _ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result(Self.unavailableError)
      return
    }
    let formatter = Self.dayFormatter()
    var calendar = Calendar.current
    calendar.timeZone = TimeZone.current
    guard
      let args = arguments as? [String: Any],
      let kind = args["kind"] as? String,
      let types = Self.historyTypes[kind],
      let endString = args["end"] as? String,
      let endDay = formatter.date(from: endString),
      let endExclusive = calendar.date(
        byAdding: .day, value: 1, to: calendar.startOfDay(for: endDay))
    else {
      result(
        FlutterError(
          code: "invalidArguments", message: "Expected {kind, start?, end}", details: nil))
      return
    }
    if let startString = args["start"] as? String {
      guard let startDay = formatter.date(from: startString) else {
        result(
          FlutterError(
            code: "invalidArguments", message: "Expected start as yyyy-MM-dd", details: nil))
        return
      }
      readHistory(
        kind, start: calendar.startOfDay(for: startDay), endExclusive: endExclusive,
        formatter: formatter, result)
      return
    }
    firstSampleDate(of: types) { first, error in
      if let error = error {
        DispatchQueue.main.async {
          result(
            FlutterError(code: "queryFailed", message: error.localizedDescription, details: nil))
        }
        return
      }
      guard let first = first, first < endExclusive else {
        DispatchQueue.main.async { result([[String: Any]]()) }
        return
      }
      self.readHistory(
        kind, start: calendar.startOfDay(for: first), endExclusive: endExclusive,
        formatter: formatter, result)
    }
  }

  private static let historyTypes: [String: [HKQuantityType]] = [
    "steps": [stepCount],
    "burned": [activeEnergy, basalEnergy],
    "eaten": [dietaryEnergy],
  ]

  /// When the oldest sample of any of [types] started, or `nil` with none.
  private func firstSampleDate(
    of types: [HKQuantityType], completion: @escaping (Date?, Error?) -> Void
  ) {
    let group = DispatchGroup()
    let lock = NSLock()
    var first: Date?
    var firstError: Error?
    for type in types {
      group.enter()
      let query = HKSampleQuery(
        sampleType: type, predicate: nil, limit: 1,
        sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)]
      ) { _, samples, error in
        lock.lock()
        if let error = error, !Self.isEmptyResult(error, notDeterminedIsEmpty: true) {
          if firstError == nil { firstError = error }
        }
        if let date = samples?.first?.startDate { first = min(first ?? date, date) }
        lock.unlock()
        group.leave()
      }
      store.execute(query)
    }
    group.notify(queue: .global(qos: .userInitiated)) { completion(first, firstError) }
  }

  private func readHistory(
    _ kind: String, start: Date, endExclusive: Date, formatter: DateFormatter,
    _ result: @escaping FlutterResult
  ) {
    let group = DispatchGroup()
    let lock = NSLock()
    // yyyy-MM-dd → wire key → value.
    var days: [String: [String: Any]] = [:]
    var firstError: Error?
    func record(_ key: String, _ byDay: [String: Double], _ error: Error?) {
      lock.lock()
      if let error = error, firstError == nil { firstError = error }
      for (day, value) in byDay {
        days[day, default: ["date": day]][key] = Self.rounded(value)
      }
      lock.unlock()
    }
    func sum(_ key: String, _ type: HKQuantityType, _ unit: HKUnit) {
      group.enter()
      queryDaily(
        type: type, unit: unit, options: .cumulativeSum, notDeterminedIsEmpty: true,
        sourcePredicate: nil, start: start, endExclusive: endExclusive, formatter: formatter
      ) { byDay, error in
        record(key, byDay, error)
        group.leave()
      }
    }
    switch kind {
    case "steps":
      sum("steps", Self.stepCount, .count())
    case "burned":
      sum("activeKcal", Self.activeEnergy, .kilocalorie())
      sum("basalKcal", Self.basalEnergy, .kilocalorie())
    default:
      group.enter()
      queryDailyBySource(
        type: Self.dietaryEnergy, unit: .kilocalorie(), start: start,
        endExclusive: endExclusive, formatter: formatter
      ) { steady, other, error in
        record("eatenKcalSteady", steady, error)
        record("eatenKcalOther", other, nil)
        group.leave()
      }
    }
    group.notify(queue: .main) {
      if let error = firstError {
        result(
          FlutterError(code: "queryFailed", message: error.localizedDescription, details: nil))
        return
      }
      result(days.sorted { $0.key < $1.key }.map { $0.value })
    }
  }

  // MARK: - weighIns

  /// Weight alone, for its year and all-time charts: `dailyTotals` over years
  /// would read every type for every day.
  private func weighIns(_ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result(Self.unavailableError)
      return
    }
    let query = HKSampleQuery(
      sampleType: Self.bodyMass, predicate: nil, limit: HKObjectQueryNoLimit,
      sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)]
    ) { _, samples, error in
      if let error = error, !Self.isEmptyResult(error, notDeterminedIsEmpty: true) {
        DispatchQueue.main.async {
          result(
            FlutterError(code: "queryFailed", message: error.localizedDescription, details: nil))
        }
        return
      }
      let formatter = Self.dayFormatter()
      var rows: [[String: Any]] = []
      for case let sample as HKQuantitySample in samples ?? [] {
        let row: [String: Any] = [
          "date": formatter.string(from: sample.startDate),
          "weightKg": sample.quantity.doubleValue(for: .gramUnit(with: .kilo)),
        ]
        // Oldest first, so a later reading the same day replaces the last.
        if rows.last?["date"] as? String == row["date"] as? String {
          rows[rows.count - 1] = row
        } else {
          rows.append(row)
        }
      }
      DispatchQueue.main.async { result(rows) }
    }
    store.execute(query)
  }

  // MARK: - dailyTotals

  private static func dayFormatter() -> DateFormatter {
    let formatter = DateFormatter()
    formatter.calendar = Calendar(identifier: .gregorian)
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = TimeZone.current
    formatter.dateFormat = "yyyy-MM-dd"
    return formatter
  }

  private func dailyTotals(_ arguments: Any?, _ result: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      result(Self.unavailableError)
      return
    }
    let formatter = Self.dayFormatter()
    guard
      let args = arguments as? [String: Any],
      let startString = args["start"] as? String,
      let endString = args["end"] as? String,
      let startDay = formatter.date(from: startString),
      let endDay = formatter.date(from: endString)
    else {
      result(
        FlutterError(
          code: "invalidArguments", message: "Expected {start, end} as yyyy-MM-dd", details: nil))
      return
    }

    var calendar = Calendar.current
    calendar.timeZone = TimeZone.current
    let start = calendar.startOfDay(for: startDay)
    let lastDay = calendar.startOfDay(for: endDay)
    guard start <= lastDay, let endExclusive = calendar.date(byAdding: .day, value: 1, to: lastDay)
    else {
      result(
        FlutterError(code: "invalidArguments", message: "start is after end", details: nil))
      return
    }

    let group = DispatchGroup()
    let lock = NSLock()
    // Wire key (`steps`, `eatenKcalSteady`, ...) → yyyy-MM-dd → value.
    var sums: [String: [String: Double]] = [:]
    var firstError: Error?
    func record(_ key: String, _ byDay: [String: Double], _ error: Error?) {
      lock.lock()
      if let error = error, firstError == nil { firstError = error }
      sums[key] = byDay
      lock.unlock()
    }

    // Weight is a type whose "not asked yet" is `nil`, not an error (see the
    // channel comment); so is every food type, below.
    let queries: [(String, HKQuantityType, HKUnit, HKStatisticsOptions, Bool)] = [
      ("steps", Self.stepCount, .count(), .cumulativeSum, false),
      ("activeKcal", Self.activeEnergy, .kilocalorie(), .cumulativeSum, false),
      ("basalKcal", Self.basalEnergy, .kilocalorie(), .cumulativeSum, false),
      ("weightKg", Self.bodyMass, .gramUnit(with: .kilo), .discreteMostRecent, true),
    ]
    for (key, type, unit, options, notDeterminedIsEmpty) in queries {
      group.enter()
      queryDaily(
        type: type, unit: unit, options: options,
        notDeterminedIsEmpty: notDeterminedIsEmpty, sourcePredicate: nil,
        start: start, endExclusive: endExclusive, formatter: formatter
      ) { byDay, error in
        record(key, byDay, error)
        group.leave()
      }
    }
    for (key, type, unit) in Self.foodQueries {
      group.enter()
      queryDailyBySource(
        type: type, unit: unit, start: start, endExclusive: endExclusive,
        formatter: formatter
      ) { steady, other, error in
        record(key + "Steady", steady, error)
        record(key + "Other", other, nil)
        group.leave()
      }
    }

    group.notify(queue: .main) {
      if let error = firstError {
        // Querying before the permission sheet was ever shown fails with
        // `errorAuthorizationNotDetermined`; after the sheet, a type the
        // user didn't allow just has no samples.
        let notDetermined =
          (error as? HKError)?.code == .errorAuthorizationNotDetermined
        result(
          FlutterError(
            code: notDetermined ? "authorizationNotDetermined" : "queryFailed",
            message: error.localizedDescription, details: nil))
        return
      }
      var rows: [[String: Any]] = []
      var day = start
      while day < endExclusive {
        let key = formatter.string(from: day)
        rows.append([
          "date": key,
          "steps": Self.rounded(sums["steps"]?[key]),
          "activeKcal": Self.rounded(sums["activeKcal"]?[key]),
          "basalKcal": Self.rounded(sums["basalKcal"]?[key]),
          "weightKg": sums["weightKg"]?[key] ?? NSNull(),
          "eatenKcalSteady": Self.rounded(sums["eatenKcalSteady"]?[key]),
          "eatenKcalOther": Self.rounded(sums["eatenKcalOther"]?[key]),
          "proteinGSteady": sums["proteinGSteady"]?[key] ?? NSNull(),
          "proteinGOther": sums["proteinGOther"]?[key] ?? NSNull(),
          "carbsGSteady": sums["carbsGSteady"]?[key] ?? NSNull(),
          "carbsGOther": sums["carbsGOther"]?[key] ?? NSNull(),
          "fatGSteady": sums["fatGSteady"]?[key] ?? NSNull(),
          "fatGOther": sums["fatGOther"]?[key] ?? NSNull(),
        ])
        guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
        day = next
      }
      result(rows)
    }
  }

  /// What was eaten, by wire key prefix: each is read split by source.
  private static let foodQueries: [(String, HKQuantityType, HKUnit)] = [
    ("eatenKcal", dietaryEnergy, .kilocalorie()),
    ("proteinG", protein, .gram()),
    ("carbsG", carbs, .gram()),
    ("fatG", fat, .gram()),
  ]

  /// Whether [error] means "nothing to read" rather than a failure: no data,
  /// or (for a type read only once asked about) a sheet not shown yet.
  private static func isEmptyResult(_ error: Error, notDeterminedIsEmpty: Bool) -> Bool {
    guard let hkError = error as? HKError else { return false }
    return hkError.code == .errorNoData
      || (notDeterminedIsEmpty && hkError.code == .errorAuthorizationNotDetermined)
  }

  /// Per-day sums of [type] in [unit], keyed by `yyyy-MM-dd`, twice: over
  /// the samples Steady wrote, and over every other source. The other
  /// sources come from an `HKSourceQuery` for the range, so their sum is a
  /// statistics query like any other (Health's own merging across those
  /// sources applies). A type not asked about yet is empty, not an error.
  private func queryDailyBySource(
    type: HKQuantityType, unit: HKUnit, start: Date, endExclusive: Date,
    formatter: DateFormatter,
    completion: @escaping (_ steady: [String: Double], _ other: [String: Double], Error?) -> Void
  ) {
    let own = HKSource.default()
    let inner = DispatchGroup()
    let lock = NSLock()
    var steady: [String: Double] = [:]
    var other: [String: Double] = [:]
    var firstError: Error?
    func record(_ error: Error?) {
      guard let error = error else { return }
      lock.lock()
      if firstError == nil { firstError = error }
      lock.unlock()
    }

    inner.enter()
    queryDaily(
      type: type, unit: unit, options: .cumulativeSum, notDeterminedIsEmpty: true,
      sourcePredicate: HKQuery.predicateForObjects(from: own),
      start: start, endExclusive: endExclusive, formatter: formatter
    ) { byDay, error in
      lock.lock()
      steady = byDay
      lock.unlock()
      record(error)
      inner.leave()
    }

    inner.enter()
    let range = HKQuery.predicateForSamples(
      withStart: start, end: endExclusive, options: .strictStartDate)
    let sources = HKSourceQuery(sampleType: type, samplePredicate: range) {
      [weak self] _, sources, error in
      if let error = error {
        if !Self.isEmptyResult(error, notDeterminedIsEmpty: true) { record(error) }
        inner.leave()
        return
      }
      let others = (sources ?? []).filter { $0.bundleIdentifier != own.bundleIdentifier }
      guard let self = self, !others.isEmpty else {
        inner.leave()
        return
      }
      self.queryDaily(
        type: type, unit: unit, options: .cumulativeSum, notDeterminedIsEmpty: true,
        sourcePredicate: HKQuery.predicateForObjects(from: others),
        start: start, endExclusive: endExclusive, formatter: formatter
      ) { byDay, error in
        lock.lock()
        other = byDay
        lock.unlock()
        record(error)
        inner.leave()
      }
    }
    store.execute(sources)

    inner.notify(queue: .global(qos: .userInitiated)) {
      completion(steady, other, firstError)
    }
  }

  /// `NSNull` for a day without samples, so the Dart side reads `null`.
  private static func rounded(_ value: Double?) -> Any {
    guard let value = value else { return NSNull() }
    return Int(value.rounded())
  }

  /// Per-day values of [type] in [unit], keyed by `yyyy-MM-dd`: the sum
  /// for `.cumulativeSum`, the latest reading for `.discreteMostRecent`.
  /// Days without samples are absent from the dictionary.
  private func queryDaily(
    type: HKQuantityType, unit: HKUnit, options: HKStatisticsOptions,
    notDeterminedIsEmpty: Bool, sourcePredicate: NSPredicate?, start: Date,
    endExclusive: Date, formatter: DateFormatter,
    completion: @escaping ([String: Double], Error?) -> Void
  ) {
    let range = HKQuery.predicateForSamples(
      withStart: start, end: endExclusive, options: .strictStartDate)
    let predicate =
      sourcePredicate.map {
        NSCompoundPredicate(andPredicateWithSubpredicates: [range, $0])
      } ?? range
    let query = HKStatisticsCollectionQuery(
      quantityType: type,
      quantitySamplePredicate: predicate,
      options: options,
      anchorDate: start,
      intervalComponents: DateComponents(day: 1))
    query.initialResultsHandler = { _, collection, error in
      if let error = error {
        // No data (including read access the user didn't allow) is not an
        // error to Steady: those days are just `nil`.
        if Self.isEmptyResult(error, notDeterminedIsEmpty: notDeterminedIsEmpty) {
          completion([:], nil)
        } else {
          completion([:], error)
        }
        return
      }
      var byDay: [String: Double] = [:]
      for statistics in collection?.statistics() ?? [] {
        let quantity =
          options.contains(.discreteMostRecent)
          ? statistics.mostRecentQuantity() : statistics.sumQuantity()
        guard let quantity = quantity else { continue }
        // Each interval starts at a local midnight (the anchor), so its
        // start date names the calendar day.
        byDay[formatter.string(from: statistics.startDate)] = quantity.doubleValue(for: unit)
      }
      completion(byDay, nil)
    }
    store.execute(query)
  }
}
