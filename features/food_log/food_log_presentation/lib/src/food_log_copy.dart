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

  // Search foods (#285).

  /// The search screen's title.
  static const searchFoods = 'Search foods';

  /// The search field's hint.
  static const searchHint = 'A food or brand';

  /// The search field, for VoiceOver.
  static const searchFieldLabel = 'Food or brand to search for';

  /// Sends the search to Open Food Facts.
  static const searchOpenFoodFacts = 'Search Open Food Facts';

  /// Under the field, before anything is searched.
  static const searchHowTo =
      'Your saved and recent foods show as you type. Search to look in Open '
      'Food Facts too.';

  /// The bar's label while Open Food Facts is searched.
  static const searchingOpenFoodFacts = 'Searching Open Food Facts';

  /// Over Open Food Facts' results.
  static const inOpenFoodFacts = 'In Open Food Facts';

  /// Under Open Food Facts' results: where the data comes from.
  static const searchCredit =
      'Product data: Open Food Facts, added by its contributors.';

  /// Open Food Facts found nothing with calories for [query].
  static String searchNothing(String query) =>
      'Open Food Facts has nothing with calories for “$query”. Try other '
      'words, add it by hand, or describe it.';

  /// Why a search didn't work.
  static String searchProblem(Failure failure) => switch (failure) {
    ProductLookupOfflineFailure() =>
      'Couldn’t reach Open Food Facts. Check your connection and try again.',
    ProductLookupTimeoutFailure() =>
      'Open Food Facts didn’t answer in time. Try again.',
    _ => 'Open Food Facts is busy just now. Try again in a minute.',
  };

  /// A result's line under its name: its brand, then its calories per
  /// serving (as recorded) or per 100 g (100 mL where its serving is in
  /// mL).
  static String searchHitDetail(FoodSearchHit hit) {
    final serving = hit.servingSize;
    final perServing = hit.kcalPerServing;
    final kcal = perServing != null && serving != null
        ? '${foodNumber(perServing.round())} cal per $serving'
        : hit.kcalPer100 != null
        ? '${foodNumber(hit.kcalPer100!.round())} cal per 100 '
              '${_mL.hasMatch(serving ?? '') ? 'mL' : 'g'}'
        : '${foodNumber(perServing!.round())} cal per serving';
    final brand = hit.brand;
    return brand == null || brand == hit.displayName ? kcal : '$brand · $kcal';
  }

  static final _mL = RegExp(r'\d\s*ml\b', caseSensitive: false);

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

  /// What VoiceOver reads before the review screen's macro totals.
  static const mealMacros = 'This meal';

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

  /// What VoiceOver reads before the day's macros on Today's food card.
  static const eatenToday = 'Eaten today';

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

  // Estimates in the background (#231).

  /// What the bar reads while a waiting meal's review is read.
  static const loadingReviewLabel = 'Loading the estimate';

  /// A meal estimated from a photo (#230).
  static const photo = 'Photo';

  /// What the row's bar reads to VoiceOver while its estimate runs.
  static const estimatingRowLabel = 'Estimating this meal';

  /// A ready meal's row, under its items: "About 640 · not counted until
  /// you check it". Nothing reaches a total before the review.
  static String readyRow(int kcal) =>
      'About ${foodNumber(kcal)} · not counted until you check it';

  /// A ready meal's button, in its row and in the banner.
  static const reviewEstimate = 'Review';

  /// A ready estimate with nothing to log.
  static const nothingFoundRow =
      'No food in that one. Add it by hand, or discard it.';

  /// Throws a waiting meal away.
  static const discard = 'Discard';

  /// "Your lunch estimate is ready": the notification's title, for a meal
  /// taken or described at [createdAt].
  static String readyTitle(DateTime createdAt) =>
      'Your ${foodMealWord(createdAt)} estimate is ready';

  /// The in-app banner (item 11's words).
  static String readyBanner(DateTime createdAt) =>
      '${readyTitle(createdAt)}. Check it, then it’s saved to Apple Health.';

  /// The notification's body: the items and "about" calories, then what
  /// happens next. iOS's Show Previews decides whether it shows on the Lock
  /// Screen.
  static String readyNotificationBody(FoodEstimate estimate) =>
      '${foodItemsSummary(estimate.items)}, about '
      '${foodNumber(estimate.totalKcal)} cal. Check it, then it’s saved to '
      'Apple Health.';

  /// Closes the banner.
  static const closeBanner = 'Close';

  /// What a failed meal's row says for [failure].
  /// [photosAvailable]: whether Snap a photo exists in this build (#230),
  /// so the described-limit copy may offer it.
  static String pendingProblem(
    FoodEstimateFailure failure, {
    bool photosAvailable = false,
  }) => switch (failure) {
    FoodEstimateServerFailure(cause: PendingEstimateStorageFailure()) =>
      couldntKeepEstimate,
    FoodEstimateBadRequestFailure(cause: FoodPhotoGoneFailure()) =>
      photoGoneRow,
    FoodEstimateOfflineFailure() || FoodEstimateServerFailure() =>
      'Couldn’t reach Steady just now. Try again, or add it by hand.',
    FoodEstimateRefusalFailure() =>
      'Couldn’t estimate that one. Add it by hand, or discard it.',
    _ => estimateProblem(failure, otherLimitReached: !photosAvailable),
  };

  /// A photo meal whose photo is gone, so it can't be sent again.
  static const photoGoneRow =
      'The photo isn’t on this iPhone any more. Add it by hand, or discard '
      'it.';

  // Snap a photo (#230).

  /// The screen's title, and the + sheet's row.
  static const snapAPhoto = 'Snap a photo';

  /// The camera's one mode in 1.2.0.
  static const foodMode = 'Food';

  /// Before iOS's camera sheet.
  static const cameraIntroTitle = 'Take a photo of your meal';

  /// What the photo is for, and how long it's kept: while its estimate
  /// waits (a failed one keeps it for Try again), a day at most.
  static const cameraIntroBody =
      'Steady estimates the meal from the photo. The photo stays on this '
      'iPhone only while its estimate is waiting, a day at most, then it’s '
      'deleted. It’s never saved to your photos.';

  /// Goes on to iOS's camera sheet.
  static const useCamera = 'Use the camera';

  /// The camera is off for Steady (Snap a photo).
  static const photoCameraOff =
      'Steady can’t use the camera. Turn it on in Settings → Steady → '
      'Camera, or choose a photo instead.';

  /// The camera isn't allowed on this iPhone at all.
  static const cameraRestricted =
      'The camera isn’t available on this iPhone. You can choose a photo '
      'instead.';

  /// The camera couldn't start or take the picture.
  static const cameraProblem =
      'The camera isn’t working just now. Choose a photo instead, or close '
      'this and try again.';

  /// The picture couldn't be read.
  static const photoUnreadable =
      'That picture couldn’t be read. Try another one.';

  /// The system photo picker.
  static const choosePhoto = 'Photos';

  /// Back to Log food's words.
  static const describeInstead = 'Describe it instead';

  /// The shutter, for VoiceOver.
  static const takePhoto = 'Take photo';

  /// What the bar reads while the photo is shrunk.
  static const preparingPhoto = 'Getting the photo ready';

  /// The optional line with a photo.
  static const photoNote = 'Anything to add? (optional)';

  /// Its example.
  static const photoNoteHint = 'I ate half';

  /// Back to the camera.
  static const retake = 'Retake';

  /// The meal or its photo couldn't be kept on this iPhone.
  static const photoNotRecorded =
      'Couldn’t keep the photo on this iPhone. Try again.';

  /// A thumbnail of the photo, for VoiceOver.
  static const photoOfMeal = 'Your photo of the meal';

  /// An estimate came back but this iPhone couldn't keep it.
  static const couldntKeepEstimate =
      'Couldn’t keep that estimate on this iPhone. Try again, or add it by '
      'hand.';

  /// The waiting meals couldn't be read (`pending_estimates.json`).
  static const cantReadWaiting =
      'Couldn’t read the meals waiting for an estimate.';

  /// A review opened for a meal that isn't waiting any more (reviewed,
  /// discarded, or more than a day old).
  static const reviewGone =
      'That estimate isn’t waiting any more. It may have been saved, '
      'discarded, or be more than a day old.';

  /// The line before iOS's notification sheet, on the first background
  /// estimate.
  static const notifyTitle = 'Know when it’s ready?';

  /// What the notification is for.
  static const notifyBody =
      'If you leave Steady, your estimate has a short time to finish, and '
      'carries on when you’re back. A notification can say when it’s ready '
      'to check. Nothing is saved to Apple Health until you do.';

  /// Goes on to iOS's sheet.
  static const notifyAllow = 'Continue';

  /// Skips it; not asked again.
  static const notNow = 'Not now';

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

  // Saved and recent foods (#237).

  /// The Save switch on the review screen and Add by hand.
  static const saveForNextTime = 'Save for next time';

  /// Under the switch while it's on.
  static const savedFoodsStayHere =
      'Saved foods stay on this iPhone. Log one again from the +.';

  /// The saved food's name field.
  static const savedNameLabel = 'Name to save it as';

  /// When the switch is on and the name is blank.
  static const savedNameNeeded = 'Give it a name to save it.';

  /// Why the review's Save switch is off: the item's amount is longer than
  /// a saved food keeps.
  static const amountTooLongToSave =
      'Its amount is too long to save. Shorten it to 60 characters or fewer '
      'to save this food.';

  /// Why the review's Save switch is off: the meal adds up to more than
  /// one Health entry takes.
  static const tooMuchToSave =
      'This meal is too much to save as one food. Save its items one at a '
      'time instead.';

  /// The + sheet's section.
  static const savedAndRecent = 'Saved and recent';

  /// The same section in the + sheet's one row (#493).
  static const again = 'Again';

  /// Its saved foods.
  static const saved = 'Saved';

  /// Its recent foods.
  static const recent = 'Recent';

  // --- See all: saved foods and meals (#369) ---

  /// Charles's line at the top of See all.
  static const seeAllGreeting = 'What’s on the menu?';

  /// The search field's hint.
  static const seeAllSearch = 'Search saved foods and meals';

  /// The tabs.
  static const seeAllAll = 'All';

  /// The Foods tab.
  static const seeAllFoods = 'Foods';

  /// The "Meal" tag on a meal in the All list.
  static const mealTag = 'Meal';

  /// Nothing saved at all.
  static const seeAllEmpty =
      'Nothing saved yet. Create a meal, or turn on “Save for next time” '
      'when you log food.';

  /// The My meals tab, with none.
  static const noMeals =
      'No meals yet. Create one from foods you often eat together.';

  /// A search that matches nothing.
  static const seeAllNoMatch = 'Nothing here matches that.';

  /// The + sheet's list heading for saved meals (#369).
  static const myMeals = 'My meals';

  /// A meal's second line: "3 items".
  static String mealDetail(int items) => items == 1 ? '1 item' : '$items items';

  /// Opens the saved foods screen.
  static const editSaved = 'See all';

  /// The amount picker's label, for VoiceOver.
  static const portionLabel = 'How much';

  /// While a tap is saving.
  static const loggingLabel = 'Saving to Apple Health';

  /// The banner, once a food is logged: "Logged Oatmeal".
  static String logged(String name) =>
      name.trim().isEmpty ? 'Logged' : 'Logged ${name.trim()}';

  /// The banner's undo.
  static const undo = 'Undo';

  /// The banner, after undo.
  static const undone = 'Removed from Apple Health';

  /// The banner, when undo couldn't remove it.
  static const undoFailed =
      'Couldn’t remove it just now. Delete it from Today instead.';

  /// The saved foods screen's title.
  static const savedFoodsTitle = 'Saved foods and meals';

  /// On the saved foods screen: editing never reaches Health.
  static const savedFoodsNote =
      'Changing or deleting a saved food doesn’t change anything you’ve '
      'already logged.';

  /// The saved foods screen with none.
  static const noSavedFoods =
      'No saved foods yet. Turn on “Save for next time” when you log food '
      'to keep it here.';

  /// Deletes one saved food.
  static const deleteSavedFood = 'Delete';

  /// A saved-food read or write that failed.
  static const savedFoodsFailed =
      'Couldn’t read or save your saved foods just now. Try again.';

  /// Settings' card title.
  static const savedFoodsCardTitle = 'Saved foods and meals';

  /// Settings' line on where they're kept.
  static const savedFoodsStorageLine =
      'Saved foods and meals stay on this iPhone. Steady doesn’t sync them. '
      'If your iPhone backs up to iCloud, they’re included in that backup, '
      'like other app data.';

  /// Settings' count: "3 saved foods".
  static String savedFoodsCount(int count) => switch (count) {
    0 => 'No saved foods',
    1 => '1 saved food',
    _ => '$count saved foods',
  };

  /// Settings' meals count: "2 meals".
  static String mealsCount(int count) => switch (count) {
    0 => 'No meals',
    1 => '1 meal',
    _ => '$count meals',
  };

  /// Settings' button to the saved foods screen.
  static const editSavedFoods = 'Edit saved foods and meals';

  /// Settings' delete button.
  static const deleteSavedFoods = 'Delete saved foods and meals';

  /// The delete dialog's title.
  static const deleteSavedFoodsTitle = 'Delete saved foods and meals?';

  /// The delete dialog's text.
  static const deleteSavedFoodsBody =
      'This removes every saved food and meal on this iPhone. Food you’ve '
      'already logged stays in Apple Health. It can’t be undone.';

  /// After deleting them.
  static const savedFoodsDeleted = 'Saved foods and meals deleted.';

  /// When deleting them failed.
  static const savedFoodsDeleteFailed =
      'Couldn’t delete saved foods and meals. Try again.';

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
    SavedFoodStorageFailure() ||
    MealStorageFailure() ||
    NotFoundFailure() => savedFoodsFailed,
    _ => healthFailed,
  };

  // --- My meals: Create a meal and the Add items picker (#368) ---

  /// The + sheet's link, and Log food's button.
  static const createMeal = 'Create a meal';

  /// The Create a meal screen's title when making a new one.
  static const createMealTitle = 'Create a meal';

  /// The title when changing a saved meal.
  static const editMealTitle = 'Edit meal';

  /// The meal name field's label.
  static const mealNameLabel = 'Meal name';

  /// The meal name field's hint.
  static const mealNameHint = 'Post-gym bowl';

  /// Under the totals: where they come from.
  static const mealTotalsCaption = 'Added up from the foods below.';

  /// The foods list heading.
  static const mealFoods = 'Foods';

  /// A new meal with no foods yet.
  static const mealNoFoods =
      'Nothing in this meal yet. Add the foods you usually eat together.';

  /// Opens the picker.
  static const addItemsToMeal = 'Add items to this meal';

  /// Saves the meal.
  static const saveMeal = 'Save meal';

  /// Deletes the meal being edited.
  static const deleteMeal = 'Delete meal';

  /// Asked before a meal is deleted.
  static const deleteMealAsk =
      'Delete this meal? What you already logged from it stays as it is.';

  /// Confirms the delete.
  static const deleteMealConfirm = 'Yes, delete it';

  /// Keeps the meal.
  static const keepMeal = 'Keep it';

  /// Under the Create a meal screen: where meals live, and what changing
  /// one does.
  static const mealStorageNote =
      'Meals stay on this iPhone, like saved foods. Changing or deleting '
      'one doesn’t change anything you’ve already logged.';

  /// Removes one food from the meal.
  static String removeMealItem(String name) => 'Remove $name';

  /// A meal's items count: "3 foods".
  static String mealItemCount(int count) =>
      count == 1 ? '1 food' : '$count foods';

  /// The meal that couldn't be read for editing.
  static const mealGone = 'That meal isn’t saved any more.';

  /// The picker's title.
  static const pickItemsTitle = 'Add items';

  /// The picker's search field.
  static const pickItemsSearch = 'Search saved foods';

  /// The picker's Saved tab.
  static const pickSaved = 'Saved';

  /// The picker's Recent tab.
  static const pickRecent = 'Recent';

  /// The picker's empty Saved tab.
  static const pickNoSaved =
      'No saved foods yet. Search all foods or add one by hand below.';

  /// The picker's empty Recent tab.
  static const pickNoRecent =
      'Nothing logged lately. Search all foods or add one by hand below.';

  /// The picker's search found nothing.
  static const pickNoMatch = 'Nothing matches that.';

  /// The picker's confirm button.
  static String addNItems(int count) => count == 0
      ? 'Add items'
      : (count == 1 ? 'Add 1 item' : 'Add $count items');

  /// Toggles a food in the picker, for VoiceOver.
  static String pickItem(String name) => 'Add $name to the meal';

  /// While a meal is being saved or deleted.
  static const savingMealLabel = 'Saving your meal';

  /// Searches Open Food Facts.
  static const searchAllFoods = 'Search all foods';

  /// The all-foods search field.
  static const searchAllFoodsHint = 'Search Open Food Facts';

  /// Adds a food typed in.
  static const addItemByHand = 'Add by hand';

  /// Confirms a food typed in.
  static const addTypedItem = 'Add to meal';

  /// An all-foods result that can't be added (no amount to work out).
  static const searchNoAmount = 'That one has no calories recorded.';

  /// Look-up failed.
  static const searchFailed = 'Couldn’t reach Open Food Facts just now.';
}
