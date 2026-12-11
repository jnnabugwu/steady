import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_estimate_limit_copy.dart';
import 'package:food_log_presentation/src/food_format.dart';
import 'package:food_log_presentation/src/food_log_flow.dart';

/// The food screens' words, in one place (issue #202; the guardrails in
/// docs/technical_decisions.md, "Voice food logging writes to Apple Health,
/// and is paid", item 10).
///
/// A log, not a judge: every number is "about" until the person changes it,
/// a low-confidence item says "rough guess" (muted, never a warning
/// colour), and nothing here is a target, "remaining", "healthy" or a
/// comparison.
abstract final class FoodLogCopy {
  // Log food: describe.

  /// The flow's title.
  static const title = 'Log food';

  /// The question over the text box.
  static const prompt = 'What did you eat?';

  /// The text box's placeholder.
  static const placeholder = 'Two scrambled eggs, toast and a latte';

  /// Under the mic, before listening.
  static const tapToSpeak = 'Tap to speak';

  /// Under the mic, while listening.
  static const listening = 'Listening… tap to stop';

  /// Said once, before the first mic tap asks for the microphone (item 4:
  /// "after a line saying the audio stays on the phone").
  static const voiceStaysHere =
      'Your voice stays on this iPhone. Steady turns it into text here, and '
      'the audio is never saved or sent.';

  /// The button under [voiceStaysHere] that goes on to iOS's prompts.
  static const voiceContinue = 'Continue';

  /// The microphone is off for Steady.
  static const microphoneOff =
      'Steady can’t use the microphone. Turn it on in Settings → Privacy & '
      'Security → Microphone, or type instead.';

  /// Speech recognition is off for Steady.
  static const speechRecognitionOff =
      'Steady can’t use speech recognition. Turn it on in Settings → Privacy '
      '& Security → Speech Recognition, or type instead.';

  /// Something took the audio while listening.
  static const listeningStopped = 'Listening stopped. Tap to speak again.';

  /// The recognizer failed.
  static const speechFailed =
      'Speech to text stopped working. You can type instead.';

  /// The paid button.
  static const estimate = 'Estimate';

  /// Under Estimate while not subscribed, beside the badge.
  static const estimateIsPaid =
      'Steady estimates the meal for you. Part of the subscription.';

  /// The way to the free path, from describing.
  static const addByHandInstead = 'Add by hand instead';

  // Estimating.

  /// While the estimate runs.
  static const estimating = 'Estimating your meal…';

  /// What the bar reads to VoiceOver.
  static const estimatingLabel = 'Estimating your meal';

  /// Stops waiting; the words stay.
  static const cancel = 'Cancel';

  // Review.

  /// The review screen's title.
  static const review = 'Review';

  /// Back from review or add by hand.
  static const back = 'Back';

  /// Muted, beside a low-confidence item's number.
  static const roughGuess = 'rough guess';

  /// Adds a blank item to the meal.
  static const addItem = 'Add an item';

  /// Under the total, always.
  static const estimatesCanBeOff =
      'Estimates can be off. Change any number before you save.';

  /// An item of 0 calories (water, black coffee): Apple Health takes at
  /// least 1 per entry, and Steady never writes a number nobody gave, so
  /// it's left out of the save rather than rounded up.
  static const noCalories = 'No calories, so it isn’t saved.';

  /// Every item is at 0 calories (or the meal is empty).
  static const nothingToSave =
      'Nothing here has calories, so there’s nothing to save to Apple '
      'Health.';

  /// The save button, on review and by hand.
  static const save = 'Save to Apple Health';

  /// What the bar reads while saving.
  static const savingLabel = 'Saving to Apple Health';

  // Read a label (#239).

  /// The label screens' title, and the + sheet's row.
  static const readALabel = 'Read a label';

  /// The label step's title.
  static const fromTheLabel = 'From the label';

  /// What the bar reads while the photo's text is read.
  static const readingLabel = 'Reading the label';

  /// Under the bar while reading.
  static const readingLabelText =
      'Reading the label on this iPhone. The photo isn’t kept or sent.';

  /// Over the per-serving fields.
  static const perServing = 'Per serving';

  /// The serving size as read, or that it wasn't.
  static String servingSize(String? size) =>
      size == null ? 'Serving size not read' : 'Serving size: $size';

  /// What wasn't read, for the person to type from the label.
  static String unreadFields(List<NutritionLabelField> fields) {
    final names = [
      for (final field in fields)
        switch (field) {
          NutritionLabelField.calories => 'calories',
          NutritionLabelField.fat => 'fat',
          NutritionLabelField.carbs => 'carbs',
          NutritionLabelField.protein => 'protein',
        },
    ];
    String listOf(List<String> names) => names.length == 1
        ? names.single
        : '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
    final it = names.length == 1 ? 'it' : 'them';
    // Calories are needed; an unread macro can be left blank.
    final macros = [
      for (final name in names)
        if (name != 'calories') name,
    ];
    final start = 'Couldn’t read the ${listOf(names)}. Type $it from the label';
    if (macros.isEmpty) return '$start.';
    if (macros.length == names.length) return '$start, or leave $it blank.';
    return '$start. The ${listOf(macros)} can be left blank.';
  }

  /// The servings chosen come to more than Apple Health takes for one item.
  static const tooMuchForOneItem =
      'That’s more than Apple Health takes for one item (5,000 cal, or '
      '1,000 g of protein, carbs or fat). Choose fewer servings.';

  /// Over the servings picker.
  static const howManyServings = 'How many servings?';

  /// The servings picker's value.
  static String servings(double servings) =>
      '${formatServings(servings)} ${servings == 1 ? 'serving' : 'servings'}';

  /// Sets the picker to the whole package.
  static String wholePackage(double servings) =>
      'Whole package (${formatServings(servings)})';

  /// What VoiceOver reads for the picker's −.
  static const fewerServings = 'Fewer servings';

  /// What VoiceOver reads for the picker's +.
  static const moreServings = 'More servings';

  /// What it comes to, beside the picker.
  static String servingsTotal(int kcal) => 'That’s ${foodNumber(kcal)} cal';

  /// On to the review.
  static const next = 'Next';

  /// Opens the camera again.
  static const readAgain = 'Read it again';

  /// No panel was found in the photo.
  static const labelNotFound =
      'Steady couldn’t find a Nutrition Facts label in that photo. Try again '
      'with the whole panel in view, flat and well lit, or add it by hand.';

  /// The camera is off for Steady.
  static const cameraOff =
      'Steady can’t use the camera. Turn it on in Settings → Steady → Camera, '
      'or add it by hand.';

  /// No camera here.
  static const cameraUnavailable =
      'The camera isn’t available here. You can add it by hand.';

  /// The camera or the reading failed.
  static const cameraFailed =
      'The camera stopped before it could read the label. Try again, or add '
      'it by hand.';

  /// Under a label's total on the review screen.
  static const fromLabelCheck =
      'Read from the label on this iPhone. Check the numbers before you save.';

  /// What the screen says for a label that couldn't be read.
  static String labelProblem(FoodCameraFailure? failure) => switch (failure) {
    null => labelNotFound,
    FoodCameraDeniedFailure() => cameraOff,
    FoodCameraUnavailableFailure() => cameraUnavailable,
    FoodCameraFailedFailure() => cameraFailed,
  };

  // Scan a barcode (#238).

  /// The barcode screens' title, and the + sheet's row.
  static const scanABarcode = 'Scan a barcode';

  /// The amount step's title.
  static const fromOpenFoodFacts = 'From Open Food Facts';

  /// Above the amount.
  static const howMuch = 'How much?';

  /// What the bar reads while the scanner is up.
  static const scanning = 'Scanning a barcode';

  /// What the bar reads while the barcode is looked up.
  static const lookingUp = 'Looking it up';

  /// Above the bar while the barcode is looked up.
  static const lookingUpText = 'Looking it up in Open Food Facts.';

  /// The credit, on the amount step and the review (ODbL).
  static const productCredit = 'Product data: Open Food Facts';

  /// The barcode, under the product's name.
  static String barcode(String code) => 'Barcode $code';

  /// What one serving holds, as recorded.
  static String perServingOf(String? servingSize) =>
      servingSize == null ? 'Per serving' : 'Per serving ($servingSize)';

  /// What 100 g (or mL) holds, as recorded.
  static String per100(String unit) => 'Per 100 $unit';

  /// The recorded values on one line: "200 cal · Protein 2 g · Carbs 22 g".
  static String productValues(ProductNutrients values) => [
    if (values.kcal case final kcal?) '${foodNumber(kcal.round())} cal',
    if (values.proteinGrams case final g?) 'Protein ${_grams(g)} g',
    if (values.carbsGrams case final g?) 'Carbs ${_grams(g)} g',
    if (values.fatGrams case final g?) 'Fat ${_grams(g)} g',
  ].join(' · ');

  /// The macros Open Food Facts doesn't have, to add on the review.
  static String productNotRecorded(ProductNutrients values) {
    final missing = [
      if (values.proteinGrams == null) 'protein',
      if (values.carbsGrams == null) 'carbs',
      if (values.fatGrams == null) 'fat',
    ];
    if (missing.isEmpty) return '';
    final names = missing.length == 1
        ? missing.single
        : '${missing.sublist(0, missing.length - 1).join(', ')} and '
              '${missing.last}';
    return 'Open Food Facts doesn’t have its $names. You can add '
        '${missing.length == 1 ? 'it' : 'them'} on the next screen.';
  }

  /// The weight field's label.
  static String amountIn(String unit) => 'Amount ($unit)';

  /// Sets the amount to the whole package.
  static String wholeProduct(double quantity, String unit) =>
      'Whole package (${_grams(quantity)} $unit)';

  /// The whole package is the amount chosen (#238).
  static String wholeProductChosen(
    double quantity,
    String unit,
    double? servings,
  ) => servings == null
      ? 'The whole package (${_grams(quantity)} $unit)'
      : 'The whole package (${_grams(quantity)} $unit, '
            '${_grams(servings)} ${servings == 1 ? 'serving' : 'servings'})';

  /// Back from the whole package to a number of servings or a weight.
  static const chooseAmountInstead = 'Choose an amount instead';

  /// The amount chosen comes to more than Apple Health takes for one item.
  static const productTooMuch =
      'That’s more than Apple Health takes for one item (5,000 cal, or '
      '1,000 g of protein, carbs or fat). Choose less.';

  /// Open Food Facts lists it at 0 calories, which Health doesn't take.
  static const productZeroCalories =
      'Open Food Facts lists this product at 0 calories, and Apple Health '
      'only saves food with calories. If its label says otherwise, read it '
      'instead, or describe it.';

  /// Opens the scanner again.
  static const scanAgain = 'Scan again';

  /// Reads the label instead.
  static const readTheLabel = 'Read the label';

  /// Describes it instead (an estimate).
  static const describeIt = 'Describe it';

  /// Under a scanned product's total on the review screen.
  static const fromProductCheck =
      'From Open Food Facts, whose data is added by its contributors. Check '
      'the numbers against the package before you save.';

  /// Open Food Facts doesn't have the barcode.
  static const productNotFound =
      'Open Food Facts doesn’t have this product yet. Read its Nutrition '
      'Facts label instead, or describe it.';

  /// Open Food Facts has it, without calories.
  static const productNoValues =
      'Open Food Facts has this product, but not its calories. Read its '
      'Nutrition Facts label instead, or describe it.';

  /// No connection.
  static const productOffline =
      'Couldn’t reach Open Food Facts. Check your connection and try again, '
      'or read the label, which works offline.';

  /// No answer in time.
  static const productTimeout =
      'Open Food Facts didn’t answer in time. Try again, or read the label.';

  /// Open Food Facts' error.
  static const productServer =
      'Open Food Facts had a problem just now. Try again in a minute, or read '
      'the label.';

  /// The camera is off for Steady (scanning).
  static const scanCameraOff =
      'Steady can’t use the camera. Turn it on in Settings → Steady → Camera, '
      'or describe it.';

  /// This iPhone can't scan.
  static const scanUnavailable =
      'Barcode scanning isn’t available on this iPhone. You can read the '
      'label or describe it.';

  /// The scanner failed.
  static const scanFailed =
      'The scanner stopped before it read a barcode. Scan again, or read the '
      'label.';

  /// What the screen says when a barcode gave nothing to log.
  static String productProblem(FoodLogProductMissing missing) =>
      switch (missing.failure) {
        null when missing.product == null => productNotFound,
        null when missing.product!.hasValues => productZeroCalories,
        null => productNoValues,
        ProductLookupOfflineFailure() => productOffline,
        ProductLookupTimeoutFailure() => productTimeout,
        ProductLookupServerFailure() => productServer,
        FoodCameraDeniedFailure() => scanCameraOff,
        FoodCameraUnavailableFailure() => scanUnavailable,
        _ => scanFailed,
      };

  static String _grams(double grams) {
    final tenth = (grams * 10).round() / 10;
    return tenth == tenth.roundToDouble()
        ? foodNumber(tenth)
        : tenth.toStringAsFixed(1);
  }

  // Editing an item.

  /// An item's name.
  static const nameLabel = 'What was it?';

  /// An item's name, by hand (where it's optional).
  static const nameOptionalLabel = 'What was it? (optional)';

  /// An item's amount.
  static const amountLabel = 'How much (optional)';

  /// An item's calories.
  static const caloriesLabel = 'Calories';

  /// Protein, in grams.
  static const proteinLabel = 'Protein (g)';

  /// Carbohydrates, in grams.
  static const carbsLabel = 'Carbs (g)';

  /// Fat, in grams.
  static const fatLabel = 'Fat (g)';

  /// The macros, by hand.
  static const macrosOptional = 'Protein, carbs and fat (optional)';

  /// Closes an item's editor.
  static const done = 'Done';

  /// Removes an item from the meal.
  static const remove = 'Remove';

  /// Calories that aren't a whole number from [minKcal] to 5,000.
  static String caloriesRange(int minKcal) =>
      'Calories are a whole number from $minKcal to 5,000.';

  /// Grams that aren't a number from 0 to 1,000.
  static const gramsRange = 'Protein, carbs and fat are up to 1,000 g each.';

  // The meal's time.

  /// Today, for the time row.
  static const today = 'Today';

  /// Yesterday, for the time row.
  static const yesterday = 'Yesterday';

  /// What VoiceOver reads for the time row's edit button.
  static const changeTime = 'Change the time';

  /// A time later than now was picked.
  static const timeInFuture = 'That’s later than now. Pick an earlier time.';

  // Add by hand.

  /// The by-hand screen's title.
  static const addByHand = 'Add by hand';

  // An entry.

  /// Under an entry's time.
  static const savedBySteady = 'Saved to Apple Health by Steady';

  /// An entry from an estimate the person checked.
  static const estimatedAndChecked = 'Estimated, then checked by you.';

  /// An entry typed by hand.
  static const typedByHand = 'Added by hand.';

  /// Edit an entry.
  static const edit = 'Edit';

  /// Delete an entry.
  static const deleteFromHealth = 'Delete from Apple Health';

  /// Asked before deleting.
  static const deleteConfirm = 'Delete this from Apple Health?';

  /// Confirms the delete.
  static const delete = 'Delete';

  /// Cancels the delete.
  static const keep = 'Keep it';

  /// Saves an edit.
  static const saveChanges = 'Save changes';

  /// The entry is gone (deleted in the Health app, or older than
  /// yesterday).
  static const entryGone =
      'That food isn’t in Apple Health any more, or it’s older than '
      'yesterday.';

  /// Back to Today from an entry.
  static const backToToday = 'Today';

  // Today's card.

  /// The card's title.
  static const foodToday = 'Food today';

  /// The card with nothing logged today.
  static const nothingYet =
      'Say or type what you ate. Steady saves it to Apple Health.';

  /// The card with nothing logged today, once logging opens from the +
  /// beside the tab bar (#229).
  static const nothingYetPlus =
      'Tap + to describe a meal or add it by hand. Steady saves it to Apple '
      'Health.';

  /// The card's button.
  static const logFood = 'Log food';

  /// The Cal AI form's note: logging the same meal twice counts it twice
  /// (the 2026-11-26 record, item 3).
  static const alreadyInCalAi =
      'Already in Cal AI? No need to log it here too.';

  /// A meal estimated from a description.
  static const described = 'Described';

  /// A meal added by hand.
  static const byHand = 'By hand';

  /// An item added by hand without a name.
  static const unnamedFood = 'Food';

  /// Today's entries couldn't be read.
  static const cantReadToday = 'Couldn’t read today’s food from Apple Health.';

  /// What the card's bar reads while loading.
  static const loadingToday = 'Loading today’s food';

  // When it doesn't work.

  /// `notFood`, or a refusal.
  static const notFood =
      'That doesn’t read like a meal. Try describing what you ate, like “a '
      'bowl of chili”.';

  /// Offline, or the server failed.
  static const couldntReach =
      'Couldn’t reach Steady just now. Your words are still here. Try again, '
      'or add it by hand.';

  /// The meal couldn't be recorded on the iPhone, so nothing was sent.
  static const notRecorded =
      'Couldn’t get that ready on this iPhone. Your words are still here. '
      'Try again, or add it by hand.';

  /// The request broke the proxy's rules.
  static const couldntSend =
      'That couldn’t be sent for an estimate. Try saying it more briefly, or '
      'add it by hand.';

  /// The proxy found no subscription that counts.
  static const notSubscribed =
      'Estimates are part of Steady’s subscription. Adding by hand is free.';

  /// Estimates were turned off in Settings.
  static const consentOff =
      'Estimates are off. Turn them on to estimate a meal, or add it by hand.';

  /// The kill switch, or a build with no proxy.
  static const turnedOff =
      'Estimates are off right now. Adding by hand still works.';

  /// App Attest isn't available.
  static const deviceNotVerified =
      'This iPhone can’t be verified, which estimates need. Adding by hand '
      'still works.';

  /// The subscription is on too many devices.
  static const deviceLimit =
      'Your subscription is in use on too many devices. Adding by hand still '
      'works.';

  /// Steady may not write food to Health.
  static const healthWriteOff =
      'Steady can’t save to Apple Health. Turn on Steady in Settings → '
      'Health → Data Access & Devices.';

  /// Health isn't on this device.
  static const healthUnavailable =
      'Apple Health isn’t available on this iPhone.';

  /// Health refused a save, edit, delete or read.
  static const healthFailed =
      'Couldn’t save to Apple Health just now. Try again.';

  /// Edits the words again.
  static const editWords = 'Edit';

  /// Sends the same words again.
  static const tryAgain = 'Try again';

  /// Opens the paywall.
  static const seePlans = 'See plans';

  /// Asks for the consent again.
  static const turnOn = 'Turn on';

  /// Opens Settings.
  static const openSettings = 'Open Settings';

  /// What the screen says for [failure], an estimate's failure, or for a
  /// `notFood` estimate when [failure] is `null`. [otherLimitReached]: see
  /// [foodEstimateLimitReachedCopy].
  static String estimateProblem(
    FoodEstimateFailure? failure, {
    bool otherLimitReached = false,
  }) => switch (failure) {
    null || FoodEstimateRefusalFailure() => notFood,
    FoodEstimateOfflineFailure() || FoodEstimateServerFailure() => couldntReach,
    FoodEstimateBadRequestFailure() => couldntSend,
    final FoodEstimateRateLimitedFailure limit => foodEstimateLimitReachedCopy(
      limit,
      otherLimitReached: otherLimitReached,
    ),
    FoodEstimateNotSubscribedFailure() => notSubscribed,
    FoodEstimateConsentNotGivenFailure() => consentOff,
    FoodEstimateTurnedOffFailure() => turnedOff,
    FoodEstimateDeviceNotVerifiedFailure() => deviceNotVerified,
    FoodEstimateDeviceLimitFailure() => deviceLimit,
  };

  /// What the screen says when saving, editing or deleting food failed.
  static String saveProblem(Object failure) => switch (failure) {
    FoodLogWriteDeniedFailure() => healthWriteOff,
    FoodLogHealthUnavailableFailure() => healthUnavailable,
    ValidationFailure(:final message) => message,
    _ => healthFailed,
  };
}
