// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'food_photo_flow.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Snap a photo's flow (#230): the camera permission (asked on the first
/// open, after a line saying the photo is deleted once it's estimated, and
/// whenever iOS doesn't say allowed), a picture from the camera or Photos,
/// shrunk on the phone, then sent in the background like a described meal
/// (`PendingMeals`). The camera itself lives in the screen
/// (`FoodPhotoModule`), which hands its pictures here.
///
/// One public method per domain event (CLAUDE.md §4). Auto-dispose: one
/// per opening of the screen.

@ProviderFor(FoodPhotoFlow)
final foodPhotoFlowProvider = FoodPhotoFlowProvider._();

/// Snap a photo's flow (#230): the camera permission (asked on the first
/// open, after a line saying the photo is deleted once it's estimated, and
/// whenever iOS doesn't say allowed), a picture from the camera or Photos,
/// shrunk on the phone, then sent in the background like a described meal
/// (`PendingMeals`). The camera itself lives in the screen
/// (`FoodPhotoModule`), which hands its pictures here.
///
/// One public method per domain event (CLAUDE.md §4). Auto-dispose: one
/// per opening of the screen.
final class FoodPhotoFlowProvider
    extends $NotifierProvider<FoodPhotoFlow, FoodPhotoState> {
  /// Snap a photo's flow (#230): the camera permission (asked on the first
  /// open, after a line saying the photo is deleted once it's estimated, and
  /// whenever iOS doesn't say allowed), a picture from the camera or Photos,
  /// shrunk on the phone, then sent in the background like a described meal
  /// (`PendingMeals`). The camera itself lives in the screen
  /// (`FoodPhotoModule`), which hands its pictures here.
  ///
  /// One public method per domain event (CLAUDE.md §4). Auto-dispose: one
  /// per opening of the screen.
  FoodPhotoFlowProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'foodPhotoFlowProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodPhotoFlowHash();

  @$internal
  @override
  FoodPhotoFlow create() => FoodPhotoFlow();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FoodPhotoState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FoodPhotoState>(value),
    );
  }
}

String _$foodPhotoFlowHash() => r'b085db9fca2f05618045b5d2e48188497a8b55ef';

/// Snap a photo's flow (#230): the camera permission (asked on the first
/// open, after a line saying the photo is deleted once it's estimated, and
/// whenever iOS doesn't say allowed), a picture from the camera or Photos,
/// shrunk on the phone, then sent in the background like a described meal
/// (`PendingMeals`). The camera itself lives in the screen
/// (`FoodPhotoModule`), which hands its pictures here.
///
/// One public method per domain event (CLAUDE.md §4). Auto-dispose: one
/// per opening of the screen.

abstract class _$FoodPhotoFlow extends $Notifier<FoodPhotoState> {
  FoodPhotoState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FoodPhotoState, FoodPhotoState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FoodPhotoState, FoodPhotoState>,
              FoodPhotoState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
