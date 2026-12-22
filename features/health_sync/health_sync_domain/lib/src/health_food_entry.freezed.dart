// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'health_food_entry.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$HealthFoodEntry {

/// One per item, written as the `SteadyEntryId` metadata key on every
/// sample of the entry. Saving an entry whose id is already in Health
/// replaces it (an edit).
 String get entryId;/// Shared by the items saved together (`SteadyMealId`).
 String get mealId;/// Calories, [minFoodEntryKcal] to [maxFoodEntryKcal].
 int get kcal;/// When it was eaten: the time on the review screen. From the start of
/// yesterday (local midnight) to now.
 DateTime get at;/// The item's name (`HKMetadataKeyFoodType`), or `null` for an entry
/// added by hand without one.
 String? get name;/// How much, as the person or the estimate put it ("12 oz";
/// `SteadyAmount`), or `null`.
 String? get amount;/// Protein in grams, 0 to [maxFoodEntryGrams], or `null` for none
/// given (no protein sample is written).
 double? get proteinGrams;/// Carbohydrates in grams, 0 to [maxFoodEntryGrams], or `null`.
 double? get carbsGrams;/// Fat in grams, 0 to [maxFoodEntryGrams], or `null`.
 double? get fatGrams;/// Whether the numbers came from an estimate the person confirmed
/// (`SteadyEstimated`), rather than typed by hand.
 bool get estimated;/// The name of the saved meal this item was logged from, as it was
/// then (`SteadyMealName`): a copy, so renaming or deleting the meal
/// later never changes it. `null` for any food that isn't from a meal,
/// and for every entry written before this existed.
 String? get mealName;/// The saved meal's id (`SteadyMealTemplateId`), so recents can tell
/// which meal an entry came from. `null` like [mealName].
 String? get mealTemplateId;
/// Create a copy of HealthFoodEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HealthFoodEntryCopyWith<HealthFoodEntry> get copyWith => _$HealthFoodEntryCopyWithImpl<HealthFoodEntry>(this as HealthFoodEntry, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as HealthFoodEntry;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HealthFoodEntry&&(identical(other.entryId, _this.entryId) || other.entryId == _this.entryId)&&(identical(other.mealId, _this.mealId) || other.mealId == _this.mealId)&&(identical(other.kcal, _this.kcal) || other.kcal == _this.kcal)&&(identical(other.at, _this.at) || other.at == _this.at)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.amount, _this.amount) || other.amount == _this.amount)&&(identical(other.proteinGrams, _this.proteinGrams) || other.proteinGrams == _this.proteinGrams)&&(identical(other.carbsGrams, _this.carbsGrams) || other.carbsGrams == _this.carbsGrams)&&(identical(other.fatGrams, _this.fatGrams) || other.fatGrams == _this.fatGrams)&&(identical(other.estimated, _this.estimated) || other.estimated == _this.estimated)&&(identical(other.mealName, _this.mealName) || other.mealName == _this.mealName)&&(identical(other.mealTemplateId, _this.mealTemplateId) || other.mealTemplateId == _this.mealTemplateId));
}


@override
int get hashCode {
  final _this = this as HealthFoodEntry;
  return Object.hash(runtimeType,_this.entryId,_this.mealId,_this.kcal,_this.at,_this.name,_this.amount,_this.proteinGrams,_this.carbsGrams,_this.fatGrams,_this.estimated,_this.mealName,_this.mealTemplateId);
}

@override
String toString() {
  final _this = this as HealthFoodEntry;
  return 'HealthFoodEntry(entryId: ${_this.entryId}, mealId: ${_this.mealId}, kcal: ${_this.kcal}, at: ${_this.at}, name: ${_this.name}, amount: ${_this.amount}, proteinGrams: ${_this.proteinGrams}, carbsGrams: ${_this.carbsGrams}, fatGrams: ${_this.fatGrams}, estimated: ${_this.estimated}, mealName: ${_this.mealName}, mealTemplateId: ${_this.mealTemplateId})';
}


}

/// @nodoc
abstract mixin class $HealthFoodEntryCopyWith<$Res>  {
  factory $HealthFoodEntryCopyWith(HealthFoodEntry value, $Res Function(HealthFoodEntry) _then) = _$HealthFoodEntryCopyWithImpl;
@useResult
$Res call({
 String entryId, String mealId, int kcal, DateTime at, String? name, String? amount, double? proteinGrams, double? carbsGrams, double? fatGrams, bool estimated, String? mealName, String? mealTemplateId
});




}
/// @nodoc
class _$HealthFoodEntryCopyWithImpl<$Res>
    implements $HealthFoodEntryCopyWith<$Res> {
  _$HealthFoodEntryCopyWithImpl(this._self, this._then);

  final HealthFoodEntry _self;
  final $Res Function(HealthFoodEntry) _then;

/// Create a copy of HealthFoodEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? entryId = null,Object? mealId = null,Object? kcal = null,Object? at = null,Object? name = freezed,Object? amount = freezed,Object? proteinGrams = freezed,Object? carbsGrams = freezed,Object? fatGrams = freezed,Object? estimated = null,Object? mealName = freezed,Object? mealTemplateId = freezed,}) {
  return _then(HealthFoodEntry(
entryId: null == entryId ? _self.entryId : entryId // ignore: cast_nullable_to_non_nullable
as String,mealId: null == mealId ? _self.mealId : mealId // ignore: cast_nullable_to_non_nullable
as String,kcal: null == kcal ? _self.kcal : kcal // ignore: cast_nullable_to_non_nullable
as int,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,amount: freezed == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String?,proteinGrams: freezed == proteinGrams ? _self.proteinGrams : proteinGrams // ignore: cast_nullable_to_non_nullable
as double?,carbsGrams: freezed == carbsGrams ? _self.carbsGrams : carbsGrams // ignore: cast_nullable_to_non_nullable
as double?,fatGrams: freezed == fatGrams ? _self.fatGrams : fatGrams // ignore: cast_nullable_to_non_nullable
as double?,estimated: null == estimated ? _self.estimated : estimated // ignore: cast_nullable_to_non_nullable
as bool,mealName: freezed == mealName ? _self.mealName : mealName // ignore: cast_nullable_to_non_nullable
as String?,mealTemplateId: freezed == mealTemplateId ? _self.mealTemplateId : mealTemplateId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [HealthFoodEntry].
extension HealthFoodEntryPatterns on HealthFoodEntry {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HealthFoodEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HealthFoodEntry() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HealthFoodEntry value)  $default,){
final _that = this;
switch (_that) {
case _HealthFoodEntry():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HealthFoodEntry value)?  $default,){
final _that = this;
switch (_that) {
case _HealthFoodEntry() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String entryId,  String mealId,  int kcal,  DateTime at,  String? name,  String? amount,  double? proteinGrams,  double? carbsGrams,  double? fatGrams,  bool estimated,  String? mealName,  String? mealTemplateId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HealthFoodEntry() when $default != null:
return $default(_that.entryId,_that.mealId,_that.kcal,_that.at,_that.name,_that.amount,_that.proteinGrams,_that.carbsGrams,_that.fatGrams,_that.estimated,_that.mealName,_that.mealTemplateId);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String entryId,  String mealId,  int kcal,  DateTime at,  String? name,  String? amount,  double? proteinGrams,  double? carbsGrams,  double? fatGrams,  bool estimated,  String? mealName,  String? mealTemplateId)  $default,) {final _that = this;
switch (_that) {
case _HealthFoodEntry():
return $default(_that.entryId,_that.mealId,_that.kcal,_that.at,_that.name,_that.amount,_that.proteinGrams,_that.carbsGrams,_that.fatGrams,_that.estimated,_that.mealName,_that.mealTemplateId);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String entryId,  String mealId,  int kcal,  DateTime at,  String? name,  String? amount,  double? proteinGrams,  double? carbsGrams,  double? fatGrams,  bool estimated,  String? mealName,  String? mealTemplateId)?  $default,) {final _that = this;
switch (_that) {
case _HealthFoodEntry() when $default != null:
return $default(_that.entryId,_that.mealId,_that.kcal,_that.at,_that.name,_that.amount,_that.proteinGrams,_that.carbsGrams,_that.fatGrams,_that.estimated,_that.mealName,_that.mealTemplateId);case _:
  return null;

}
}

}

/// @nodoc


class _HealthFoodEntry implements HealthFoodEntry {
  const _HealthFoodEntry({required this.entryId, required this.mealId, required this.kcal, required this.at, this.name, this.amount, this.proteinGrams, this.carbsGrams, this.fatGrams, this.estimated = false, this.mealName, this.mealTemplateId});
  

/// One per item, written as the `SteadyEntryId` metadata key on every
/// sample of the entry. Saving an entry whose id is already in Health
/// replaces it (an edit).
@override final  String entryId;
/// Shared by the items saved together (`SteadyMealId`).
@override final  String mealId;
/// Calories, [minFoodEntryKcal] to [maxFoodEntryKcal].
@override final  int kcal;
/// When it was eaten: the time on the review screen. From the start of
/// yesterday (local midnight) to now.
@override final  DateTime at;
/// The item's name (`HKMetadataKeyFoodType`), or `null` for an entry
/// added by hand without one.
@override final  String? name;
/// How much, as the person or the estimate put it ("12 oz";
/// `SteadyAmount`), or `null`.
@override final  String? amount;
/// Protein in grams, 0 to [maxFoodEntryGrams], or `null` for none
/// given (no protein sample is written).
@override final  double? proteinGrams;
/// Carbohydrates in grams, 0 to [maxFoodEntryGrams], or `null`.
@override final  double? carbsGrams;
/// Fat in grams, 0 to [maxFoodEntryGrams], or `null`.
@override final  double? fatGrams;
/// Whether the numbers came from an estimate the person confirmed
/// (`SteadyEstimated`), rather than typed by hand.
@override@JsonKey() final  bool estimated;
/// The name of the saved meal this item was logged from, as it was
/// then (`SteadyMealName`): a copy, so renaming or deleting the meal
/// later never changes it. `null` for any food that isn't from a meal,
/// and for every entry written before this existed.
@override final  String? mealName;
/// The saved meal's id (`SteadyMealTemplateId`), so recents can tell
/// which meal an entry came from. `null` like [mealName].
@override final  String? mealTemplateId;

/// Create a copy of HealthFoodEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HealthFoodEntryCopyWith<_HealthFoodEntry> get copyWith => __$HealthFoodEntryCopyWithImpl<_HealthFoodEntry>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HealthFoodEntry&&(identical(other.entryId, entryId) || other.entryId == entryId)&&(identical(other.mealId, mealId) || other.mealId == mealId)&&(identical(other.kcal, kcal) || other.kcal == kcal)&&(identical(other.at, at) || other.at == at)&&(identical(other.name, name) || other.name == name)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.proteinGrams, proteinGrams) || other.proteinGrams == proteinGrams)&&(identical(other.carbsGrams, carbsGrams) || other.carbsGrams == carbsGrams)&&(identical(other.fatGrams, fatGrams) || other.fatGrams == fatGrams)&&(identical(other.estimated, estimated) || other.estimated == estimated)&&(identical(other.mealName, mealName) || other.mealName == mealName)&&(identical(other.mealTemplateId, mealTemplateId) || other.mealTemplateId == mealTemplateId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,entryId,mealId,kcal,at,name,amount,proteinGrams,carbsGrams,fatGrams,estimated,mealName,mealTemplateId);
}

@override
String toString() {
    return 'HealthFoodEntry(entryId: $entryId, mealId: $mealId, kcal: $kcal, at: $at, name: $name, amount: $amount, proteinGrams: $proteinGrams, carbsGrams: $carbsGrams, fatGrams: $fatGrams, estimated: $estimated, mealName: $mealName, mealTemplateId: $mealTemplateId)';
}


}

/// @nodoc
abstract mixin class _$HealthFoodEntryCopyWith<$Res> implements $HealthFoodEntryCopyWith<$Res> {
  factory _$HealthFoodEntryCopyWith(_HealthFoodEntry value, $Res Function(_HealthFoodEntry) _then) = __$HealthFoodEntryCopyWithImpl;
@override @useResult
$Res call({
 String entryId, String mealId, int kcal, DateTime at, String? name, String? amount, double? proteinGrams, double? carbsGrams, double? fatGrams, bool estimated, String? mealName, String? mealTemplateId
});




}
/// @nodoc
class __$HealthFoodEntryCopyWithImpl<$Res>
    implements _$HealthFoodEntryCopyWith<$Res> {
  __$HealthFoodEntryCopyWithImpl(this._self, this._then);

  final _HealthFoodEntry _self;
  final $Res Function(_HealthFoodEntry) _then;

/// Create a copy of HealthFoodEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? entryId = null,Object? mealId = null,Object? kcal = null,Object? at = null,Object? name = freezed,Object? amount = freezed,Object? proteinGrams = freezed,Object? carbsGrams = freezed,Object? fatGrams = freezed,Object? estimated = null,Object? mealName = freezed,Object? mealTemplateId = freezed,}) {
  return _then(_HealthFoodEntry(
entryId: null == entryId ? _self.entryId : entryId // ignore: cast_nullable_to_non_nullable
as String,mealId: null == mealId ? _self.mealId : mealId // ignore: cast_nullable_to_non_nullable
as String,kcal: null == kcal ? _self.kcal : kcal // ignore: cast_nullable_to_non_nullable
as int,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,amount: freezed == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String?,proteinGrams: freezed == proteinGrams ? _self.proteinGrams : proteinGrams // ignore: cast_nullable_to_non_nullable
as double?,carbsGrams: freezed == carbsGrams ? _self.carbsGrams : carbsGrams // ignore: cast_nullable_to_non_nullable
as double?,fatGrams: freezed == fatGrams ? _self.fatGrams : fatGrams // ignore: cast_nullable_to_non_nullable
as double?,estimated: null == estimated ? _self.estimated : estimated // ignore: cast_nullable_to_non_nullable
as bool,mealName: freezed == mealName ? _self.mealName : mealName // ignore: cast_nullable_to_non_nullable
as String?,mealTemplateId: freezed == mealTemplateId ? _self.mealTemplateId : mealTemplateId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
