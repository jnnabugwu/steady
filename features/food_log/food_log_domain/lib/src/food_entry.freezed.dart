// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'food_entry.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$FoodEntry {

/// This item's id, on every Health sample written for it. Saving an
/// entry with the same id replaces it (an edit).
 String get entryId;/// Shared by the items saved together.
 String get mealId;/// Calories, [foodItemMinKcal] to [foodItemMaxKcal].
 int get kcal;/// When it was eaten: the time on the review screen.
 DateTime get loggedAt;/// The item's name, or `null` for one added by hand without one.
 String? get name;/// How much ("12 oz"), or `null`.
 String? get amount;/// Protein in grams, 0 to [foodItemMaxGrams], or `null` for none given.
 double? get proteinGrams;/// Carbohydrates in grams, like [proteinGrams].
 double? get carbsGrams;/// Fat in grams, like [proteinGrams].
 double? get fatGrams;/// Whether the numbers came from an estimate the person confirmed,
/// rather than typed by hand.
 bool get estimated;/// The name of the saved meal this item was logged from, as it was
/// then: a copy, so renaming or deleting the meal later never changes
/// it. `null` for food that isn't from a meal and for entries from
/// before meals.
 String? get mealName;/// The saved meal's id, so recents can tell which meal an entry came
/// from. `null` like [mealName].
 String? get mealTemplateId;
/// Create a copy of FoodEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FoodEntryCopyWith<FoodEntry> get copyWith => _$FoodEntryCopyWithImpl<FoodEntry>(this as FoodEntry, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as FoodEntry;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FoodEntry&&(identical(other.entryId, _this.entryId) || other.entryId == _this.entryId)&&(identical(other.mealId, _this.mealId) || other.mealId == _this.mealId)&&(identical(other.kcal, _this.kcal) || other.kcal == _this.kcal)&&(identical(other.loggedAt, _this.loggedAt) || other.loggedAt == _this.loggedAt)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.amount, _this.amount) || other.amount == _this.amount)&&(identical(other.proteinGrams, _this.proteinGrams) || other.proteinGrams == _this.proteinGrams)&&(identical(other.carbsGrams, _this.carbsGrams) || other.carbsGrams == _this.carbsGrams)&&(identical(other.fatGrams, _this.fatGrams) || other.fatGrams == _this.fatGrams)&&(identical(other.estimated, _this.estimated) || other.estimated == _this.estimated)&&(identical(other.mealName, _this.mealName) || other.mealName == _this.mealName)&&(identical(other.mealTemplateId, _this.mealTemplateId) || other.mealTemplateId == _this.mealTemplateId));
}


@override
int get hashCode {
  final _this = this as FoodEntry;
  return Object.hash(runtimeType,_this.entryId,_this.mealId,_this.kcal,_this.loggedAt,_this.name,_this.amount,_this.proteinGrams,_this.carbsGrams,_this.fatGrams,_this.estimated,_this.mealName,_this.mealTemplateId);
}

@override
String toString() {
  final _this = this as FoodEntry;
  return 'FoodEntry(entryId: ${_this.entryId}, mealId: ${_this.mealId}, kcal: ${_this.kcal}, loggedAt: ${_this.loggedAt}, name: ${_this.name}, amount: ${_this.amount}, proteinGrams: ${_this.proteinGrams}, carbsGrams: ${_this.carbsGrams}, fatGrams: ${_this.fatGrams}, estimated: ${_this.estimated}, mealName: ${_this.mealName}, mealTemplateId: ${_this.mealTemplateId})';
}


}

/// @nodoc
abstract mixin class $FoodEntryCopyWith<$Res>  {
  factory $FoodEntryCopyWith(FoodEntry value, $Res Function(FoodEntry) _then) = _$FoodEntryCopyWithImpl;
@useResult
$Res call({
 String entryId, String mealId, int kcal, DateTime loggedAt, String? name, String? amount, double? proteinGrams, double? carbsGrams, double? fatGrams, bool estimated, String? mealName, String? mealTemplateId
});




}
/// @nodoc
class _$FoodEntryCopyWithImpl<$Res>
    implements $FoodEntryCopyWith<$Res> {
  _$FoodEntryCopyWithImpl(this._self, this._then);

  final FoodEntry _self;
  final $Res Function(FoodEntry) _then;

/// Create a copy of FoodEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? entryId = null,Object? mealId = null,Object? kcal = null,Object? loggedAt = null,Object? name = freezed,Object? amount = freezed,Object? proteinGrams = freezed,Object? carbsGrams = freezed,Object? fatGrams = freezed,Object? estimated = null,Object? mealName = freezed,Object? mealTemplateId = freezed,}) {
  return _then(FoodEntry(
entryId: null == entryId ? _self.entryId : entryId // ignore: cast_nullable_to_non_nullable
as String,mealId: null == mealId ? _self.mealId : mealId // ignore: cast_nullable_to_non_nullable
as String,kcal: null == kcal ? _self.kcal : kcal // ignore: cast_nullable_to_non_nullable
as int,loggedAt: null == loggedAt ? _self.loggedAt : loggedAt // ignore: cast_nullable_to_non_nullable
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


/// Adds pattern-matching-related methods to [FoodEntry].
extension FoodEntryPatterns on FoodEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FoodEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FoodEntry() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FoodEntry value)  $default,){
final _that = this;
switch (_that) {
case _FoodEntry():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FoodEntry value)?  $default,){
final _that = this;
switch (_that) {
case _FoodEntry() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String entryId,  String mealId,  int kcal,  DateTime loggedAt,  String? name,  String? amount,  double? proteinGrams,  double? carbsGrams,  double? fatGrams,  bool estimated,  String? mealName,  String? mealTemplateId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FoodEntry() when $default != null:
return $default(_that.entryId,_that.mealId,_that.kcal,_that.loggedAt,_that.name,_that.amount,_that.proteinGrams,_that.carbsGrams,_that.fatGrams,_that.estimated,_that.mealName,_that.mealTemplateId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String entryId,  String mealId,  int kcal,  DateTime loggedAt,  String? name,  String? amount,  double? proteinGrams,  double? carbsGrams,  double? fatGrams,  bool estimated,  String? mealName,  String? mealTemplateId)  $default,) {final _that = this;
switch (_that) {
case _FoodEntry():
return $default(_that.entryId,_that.mealId,_that.kcal,_that.loggedAt,_that.name,_that.amount,_that.proteinGrams,_that.carbsGrams,_that.fatGrams,_that.estimated,_that.mealName,_that.mealTemplateId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String entryId,  String mealId,  int kcal,  DateTime loggedAt,  String? name,  String? amount,  double? proteinGrams,  double? carbsGrams,  double? fatGrams,  bool estimated,  String? mealName,  String? mealTemplateId)?  $default,) {final _that = this;
switch (_that) {
case _FoodEntry() when $default != null:
return $default(_that.entryId,_that.mealId,_that.kcal,_that.loggedAt,_that.name,_that.amount,_that.proteinGrams,_that.carbsGrams,_that.fatGrams,_that.estimated,_that.mealName,_that.mealTemplateId);case _:
  return null;

}
}

}

/// @nodoc


class _FoodEntry implements FoodEntry {
  const _FoodEntry({required this.entryId, required this.mealId, required this.kcal, required this.loggedAt, this.name, this.amount, this.proteinGrams, this.carbsGrams, this.fatGrams, this.estimated = false, this.mealName, this.mealTemplateId});
  

/// This item's id, on every Health sample written for it. Saving an
/// entry with the same id replaces it (an edit).
@override final  String entryId;
/// Shared by the items saved together.
@override final  String mealId;
/// Calories, [foodItemMinKcal] to [foodItemMaxKcal].
@override final  int kcal;
/// When it was eaten: the time on the review screen.
@override final  DateTime loggedAt;
/// The item's name, or `null` for one added by hand without one.
@override final  String? name;
/// How much ("12 oz"), or `null`.
@override final  String? amount;
/// Protein in grams, 0 to [foodItemMaxGrams], or `null` for none given.
@override final  double? proteinGrams;
/// Carbohydrates in grams, like [proteinGrams].
@override final  double? carbsGrams;
/// Fat in grams, like [proteinGrams].
@override final  double? fatGrams;
/// Whether the numbers came from an estimate the person confirmed,
/// rather than typed by hand.
@override@JsonKey() final  bool estimated;
/// The name of the saved meal this item was logged from, as it was
/// then: a copy, so renaming or deleting the meal later never changes
/// it. `null` for food that isn't from a meal and for entries from
/// before meals.
@override final  String? mealName;
/// The saved meal's id, so recents can tell which meal an entry came
/// from. `null` like [mealName].
@override final  String? mealTemplateId;

/// Create a copy of FoodEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FoodEntryCopyWith<_FoodEntry> get copyWith => __$FoodEntryCopyWithImpl<_FoodEntry>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FoodEntry&&(identical(other.entryId, entryId) || other.entryId == entryId)&&(identical(other.mealId, mealId) || other.mealId == mealId)&&(identical(other.kcal, kcal) || other.kcal == kcal)&&(identical(other.loggedAt, loggedAt) || other.loggedAt == loggedAt)&&(identical(other.name, name) || other.name == name)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.proteinGrams, proteinGrams) || other.proteinGrams == proteinGrams)&&(identical(other.carbsGrams, carbsGrams) || other.carbsGrams == carbsGrams)&&(identical(other.fatGrams, fatGrams) || other.fatGrams == fatGrams)&&(identical(other.estimated, estimated) || other.estimated == estimated)&&(identical(other.mealName, mealName) || other.mealName == mealName)&&(identical(other.mealTemplateId, mealTemplateId) || other.mealTemplateId == mealTemplateId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,entryId,mealId,kcal,loggedAt,name,amount,proteinGrams,carbsGrams,fatGrams,estimated,mealName,mealTemplateId);
}

@override
String toString() {
    return 'FoodEntry(entryId: $entryId, mealId: $mealId, kcal: $kcal, loggedAt: $loggedAt, name: $name, amount: $amount, proteinGrams: $proteinGrams, carbsGrams: $carbsGrams, fatGrams: $fatGrams, estimated: $estimated, mealName: $mealName, mealTemplateId: $mealTemplateId)';
}


}

/// @nodoc
abstract mixin class _$FoodEntryCopyWith<$Res> implements $FoodEntryCopyWith<$Res> {
  factory _$FoodEntryCopyWith(_FoodEntry value, $Res Function(_FoodEntry) _then) = __$FoodEntryCopyWithImpl;
@override @useResult
$Res call({
 String entryId, String mealId, int kcal, DateTime loggedAt, String? name, String? amount, double? proteinGrams, double? carbsGrams, double? fatGrams, bool estimated, String? mealName, String? mealTemplateId
});




}
/// @nodoc
class __$FoodEntryCopyWithImpl<$Res>
    implements _$FoodEntryCopyWith<$Res> {
  __$FoodEntryCopyWithImpl(this._self, this._then);

  final _FoodEntry _self;
  final $Res Function(_FoodEntry) _then;

/// Create a copy of FoodEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? entryId = null,Object? mealId = null,Object? kcal = null,Object? loggedAt = null,Object? name = freezed,Object? amount = freezed,Object? proteinGrams = freezed,Object? carbsGrams = freezed,Object? fatGrams = freezed,Object? estimated = null,Object? mealName = freezed,Object? mealTemplateId = freezed,}) {
  return _then(_FoodEntry(
entryId: null == entryId ? _self.entryId : entryId // ignore: cast_nullable_to_non_nullable
as String,mealId: null == mealId ? _self.mealId : mealId // ignore: cast_nullable_to_non_nullable
as String,kcal: null == kcal ? _self.kcal : kcal // ignore: cast_nullable_to_non_nullable
as int,loggedAt: null == loggedAt ? _self.loggedAt : loggedAt // ignore: cast_nullable_to_non_nullable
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

/// @nodoc
mixin _$FoodItemDraft {

/// Calories, [foodItemMinKcal] to [foodItemMaxKcal].
 int get kcal;/// The item's name, or `null` (adding by hand needs only calories).
 String? get name;/// How much, or `null`.
 String? get amount;/// Protein in grams, 0 to [foodItemMaxGrams], or `null`.
 double? get proteinGrams;/// Carbohydrates in grams, or `null`.
 double? get carbsGrams;/// Fat in grams, or `null`.
 double? get fatGrams;/// Whether the numbers came from an estimate (the person still
/// confirmed them on the review screen).
 bool get estimated;
/// Create a copy of FoodItemDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FoodItemDraftCopyWith<FoodItemDraft> get copyWith => _$FoodItemDraftCopyWithImpl<FoodItemDraft>(this as FoodItemDraft, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as FoodItemDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FoodItemDraft&&(identical(other.kcal, _this.kcal) || other.kcal == _this.kcal)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.amount, _this.amount) || other.amount == _this.amount)&&(identical(other.proteinGrams, _this.proteinGrams) || other.proteinGrams == _this.proteinGrams)&&(identical(other.carbsGrams, _this.carbsGrams) || other.carbsGrams == _this.carbsGrams)&&(identical(other.fatGrams, _this.fatGrams) || other.fatGrams == _this.fatGrams)&&(identical(other.estimated, _this.estimated) || other.estimated == _this.estimated));
}


@override
int get hashCode {
  final _this = this as FoodItemDraft;
  return Object.hash(runtimeType,_this.kcal,_this.name,_this.amount,_this.proteinGrams,_this.carbsGrams,_this.fatGrams,_this.estimated);
}

@override
String toString() {
  final _this = this as FoodItemDraft;
  return 'FoodItemDraft(kcal: ${_this.kcal}, name: ${_this.name}, amount: ${_this.amount}, proteinGrams: ${_this.proteinGrams}, carbsGrams: ${_this.carbsGrams}, fatGrams: ${_this.fatGrams}, estimated: ${_this.estimated})';
}


}

/// @nodoc
abstract mixin class $FoodItemDraftCopyWith<$Res>  {
  factory $FoodItemDraftCopyWith(FoodItemDraft value, $Res Function(FoodItemDraft) _then) = _$FoodItemDraftCopyWithImpl;
@useResult
$Res call({
 int kcal, String? name, String? amount, double? proteinGrams, double? carbsGrams, double? fatGrams, bool estimated
});




}
/// @nodoc
class _$FoodItemDraftCopyWithImpl<$Res>
    implements $FoodItemDraftCopyWith<$Res> {
  _$FoodItemDraftCopyWithImpl(this._self, this._then);

  final FoodItemDraft _self;
  final $Res Function(FoodItemDraft) _then;

/// Create a copy of FoodItemDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kcal = null,Object? name = freezed,Object? amount = freezed,Object? proteinGrams = freezed,Object? carbsGrams = freezed,Object? fatGrams = freezed,Object? estimated = null,}) {
  return _then(FoodItemDraft(
kcal: null == kcal ? _self.kcal : kcal // ignore: cast_nullable_to_non_nullable
as int,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,amount: freezed == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String?,proteinGrams: freezed == proteinGrams ? _self.proteinGrams : proteinGrams // ignore: cast_nullable_to_non_nullable
as double?,carbsGrams: freezed == carbsGrams ? _self.carbsGrams : carbsGrams // ignore: cast_nullable_to_non_nullable
as double?,fatGrams: freezed == fatGrams ? _self.fatGrams : fatGrams // ignore: cast_nullable_to_non_nullable
as double?,estimated: null == estimated ? _self.estimated : estimated // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [FoodItemDraft].
extension FoodItemDraftPatterns on FoodItemDraft {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FoodItemDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FoodItemDraft() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FoodItemDraft value)  $default,){
final _that = this;
switch (_that) {
case _FoodItemDraft():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FoodItemDraft value)?  $default,){
final _that = this;
switch (_that) {
case _FoodItemDraft() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int kcal,  String? name,  String? amount,  double? proteinGrams,  double? carbsGrams,  double? fatGrams,  bool estimated)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FoodItemDraft() when $default != null:
return $default(_that.kcal,_that.name,_that.amount,_that.proteinGrams,_that.carbsGrams,_that.fatGrams,_that.estimated);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int kcal,  String? name,  String? amount,  double? proteinGrams,  double? carbsGrams,  double? fatGrams,  bool estimated)  $default,) {final _that = this;
switch (_that) {
case _FoodItemDraft():
return $default(_that.kcal,_that.name,_that.amount,_that.proteinGrams,_that.carbsGrams,_that.fatGrams,_that.estimated);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int kcal,  String? name,  String? amount,  double? proteinGrams,  double? carbsGrams,  double? fatGrams,  bool estimated)?  $default,) {final _that = this;
switch (_that) {
case _FoodItemDraft() when $default != null:
return $default(_that.kcal,_that.name,_that.amount,_that.proteinGrams,_that.carbsGrams,_that.fatGrams,_that.estimated);case _:
  return null;

}
}

}

/// @nodoc


class _FoodItemDraft implements FoodItemDraft {
  const _FoodItemDraft({required this.kcal, this.name, this.amount, this.proteinGrams, this.carbsGrams, this.fatGrams, this.estimated = false});
  

/// Calories, [foodItemMinKcal] to [foodItemMaxKcal].
@override final  int kcal;
/// The item's name, or `null` (adding by hand needs only calories).
@override final  String? name;
/// How much, or `null`.
@override final  String? amount;
/// Protein in grams, 0 to [foodItemMaxGrams], or `null`.
@override final  double? proteinGrams;
/// Carbohydrates in grams, or `null`.
@override final  double? carbsGrams;
/// Fat in grams, or `null`.
@override final  double? fatGrams;
/// Whether the numbers came from an estimate (the person still
/// confirmed them on the review screen).
@override@JsonKey() final  bool estimated;

/// Create a copy of FoodItemDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FoodItemDraftCopyWith<_FoodItemDraft> get copyWith => __$FoodItemDraftCopyWithImpl<_FoodItemDraft>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FoodItemDraft&&(identical(other.kcal, kcal) || other.kcal == kcal)&&(identical(other.name, name) || other.name == name)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.proteinGrams, proteinGrams) || other.proteinGrams == proteinGrams)&&(identical(other.carbsGrams, carbsGrams) || other.carbsGrams == carbsGrams)&&(identical(other.fatGrams, fatGrams) || other.fatGrams == fatGrams)&&(identical(other.estimated, estimated) || other.estimated == estimated));
}


@override
int get hashCode {
    return Object.hash(runtimeType,kcal,name,amount,proteinGrams,carbsGrams,fatGrams,estimated);
}

@override
String toString() {
    return 'FoodItemDraft(kcal: $kcal, name: $name, amount: $amount, proteinGrams: $proteinGrams, carbsGrams: $carbsGrams, fatGrams: $fatGrams, estimated: $estimated)';
}


}

/// @nodoc
abstract mixin class _$FoodItemDraftCopyWith<$Res> implements $FoodItemDraftCopyWith<$Res> {
  factory _$FoodItemDraftCopyWith(_FoodItemDraft value, $Res Function(_FoodItemDraft) _then) = __$FoodItemDraftCopyWithImpl;
@override @useResult
$Res call({
 int kcal, String? name, String? amount, double? proteinGrams, double? carbsGrams, double? fatGrams, bool estimated
});




}
/// @nodoc
class __$FoodItemDraftCopyWithImpl<$Res>
    implements _$FoodItemDraftCopyWith<$Res> {
  __$FoodItemDraftCopyWithImpl(this._self, this._then);

  final _FoodItemDraft _self;
  final $Res Function(_FoodItemDraft) _then;

/// Create a copy of FoodItemDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kcal = null,Object? name = freezed,Object? amount = freezed,Object? proteinGrams = freezed,Object? carbsGrams = freezed,Object? fatGrams = freezed,Object? estimated = null,}) {
  return _then(_FoodItemDraft(
kcal: null == kcal ? _self.kcal : kcal // ignore: cast_nullable_to_non_nullable
as int,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,amount: freezed == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String?,proteinGrams: freezed == proteinGrams ? _self.proteinGrams : proteinGrams // ignore: cast_nullable_to_non_nullable
as double?,carbsGrams: freezed == carbsGrams ? _self.carbsGrams : carbsGrams // ignore: cast_nullable_to_non_nullable
as double?,fatGrams: freezed == fatGrams ? _self.fatGrams : fatGrams // ignore: cast_nullable_to_non_nullable
as double?,estimated: null == estimated ? _self.estimated : estimated // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
