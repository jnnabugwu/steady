// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'saved_food.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SavedFood {

/// Made by the repository; never shown.
 String get id;/// The name the person gave it. Never blank, at most
/// [savedFoodMaxTextChars], and no two saved foods share one
/// ([savedFoodNameKey]).
 String get name;/// Calories for one portion, [foodItemMinKcal] to [foodItemMaxKcal].
 int get kcal;/// When it was first saved, in UTC.
 DateTime get savedAt;/// How much one portion is ("1 bowl"), or `null`.
 String? get amount;/// Protein in grams, 0 to [foodItemMaxGrams], or `null` for none given.
 double? get proteinGrams;/// Carbohydrates in grams, like [proteinGrams].
 double? get carbsGrams;/// Fat in grams, like [proteinGrams].
 double? get fatGrams;/// Whether the numbers came from an estimate the person confirmed: the
/// entries it logs say so too, as the first one did.
 bool get estimated;
/// Create a copy of SavedFood
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SavedFoodCopyWith<SavedFood> get copyWith => _$SavedFoodCopyWithImpl<SavedFood>(this as SavedFood, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SavedFood;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SavedFood&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.kcal, _this.kcal) || other.kcal == _this.kcal)&&(identical(other.savedAt, _this.savedAt) || other.savedAt == _this.savedAt)&&(identical(other.amount, _this.amount) || other.amount == _this.amount)&&(identical(other.proteinGrams, _this.proteinGrams) || other.proteinGrams == _this.proteinGrams)&&(identical(other.carbsGrams, _this.carbsGrams) || other.carbsGrams == _this.carbsGrams)&&(identical(other.fatGrams, _this.fatGrams) || other.fatGrams == _this.fatGrams)&&(identical(other.estimated, _this.estimated) || other.estimated == _this.estimated));
}


@override
int get hashCode {
  final _this = this as SavedFood;
  return Object.hash(runtimeType,_this.id,_this.name,_this.kcal,_this.savedAt,_this.amount,_this.proteinGrams,_this.carbsGrams,_this.fatGrams,_this.estimated);
}

@override
String toString() {
  final _this = this as SavedFood;
  return 'SavedFood(id: ${_this.id}, name: ${_this.name}, kcal: ${_this.kcal}, savedAt: ${_this.savedAt}, amount: ${_this.amount}, proteinGrams: ${_this.proteinGrams}, carbsGrams: ${_this.carbsGrams}, fatGrams: ${_this.fatGrams}, estimated: ${_this.estimated})';
}


}

/// @nodoc
abstract mixin class $SavedFoodCopyWith<$Res>  {
  factory $SavedFoodCopyWith(SavedFood value, $Res Function(SavedFood) _then) = _$SavedFoodCopyWithImpl;
@useResult
$Res call({
 String id, String name, int kcal, DateTime savedAt, String? amount, double? proteinGrams, double? carbsGrams, double? fatGrams, bool estimated
});




}
/// @nodoc
class _$SavedFoodCopyWithImpl<$Res>
    implements $SavedFoodCopyWith<$Res> {
  _$SavedFoodCopyWithImpl(this._self, this._then);

  final SavedFood _self;
  final $Res Function(SavedFood) _then;

/// Create a copy of SavedFood
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? kcal = null,Object? savedAt = null,Object? amount = freezed,Object? proteinGrams = freezed,Object? carbsGrams = freezed,Object? fatGrams = freezed,Object? estimated = null,}) {
  return _then(SavedFood(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kcal: null == kcal ? _self.kcal : kcal // ignore: cast_nullable_to_non_nullable
as int,savedAt: null == savedAt ? _self.savedAt : savedAt // ignore: cast_nullable_to_non_nullable
as DateTime,amount: freezed == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String?,proteinGrams: freezed == proteinGrams ? _self.proteinGrams : proteinGrams // ignore: cast_nullable_to_non_nullable
as double?,carbsGrams: freezed == carbsGrams ? _self.carbsGrams : carbsGrams // ignore: cast_nullable_to_non_nullable
as double?,fatGrams: freezed == fatGrams ? _self.fatGrams : fatGrams // ignore: cast_nullable_to_non_nullable
as double?,estimated: null == estimated ? _self.estimated : estimated // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [SavedFood].
extension SavedFoodPatterns on SavedFood {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SavedFood value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SavedFood() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SavedFood value)  $default,){
final _that = this;
switch (_that) {
case _SavedFood():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SavedFood value)?  $default,){
final _that = this;
switch (_that) {
case _SavedFood() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  int kcal,  DateTime savedAt,  String? amount,  double? proteinGrams,  double? carbsGrams,  double? fatGrams,  bool estimated)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SavedFood() when $default != null:
return $default(_that.id,_that.name,_that.kcal,_that.savedAt,_that.amount,_that.proteinGrams,_that.carbsGrams,_that.fatGrams,_that.estimated);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  int kcal,  DateTime savedAt,  String? amount,  double? proteinGrams,  double? carbsGrams,  double? fatGrams,  bool estimated)  $default,) {final _that = this;
switch (_that) {
case _SavedFood():
return $default(_that.id,_that.name,_that.kcal,_that.savedAt,_that.amount,_that.proteinGrams,_that.carbsGrams,_that.fatGrams,_that.estimated);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  int kcal,  DateTime savedAt,  String? amount,  double? proteinGrams,  double? carbsGrams,  double? fatGrams,  bool estimated)?  $default,) {final _that = this;
switch (_that) {
case _SavedFood() when $default != null:
return $default(_that.id,_that.name,_that.kcal,_that.savedAt,_that.amount,_that.proteinGrams,_that.carbsGrams,_that.fatGrams,_that.estimated);case _:
  return null;

}
}

}

/// @nodoc


class _SavedFood extends SavedFood {
  const _SavedFood({required this.id, required this.name, required this.kcal, required this.savedAt, this.amount, this.proteinGrams, this.carbsGrams, this.fatGrams, this.estimated = false}): super._();
  

/// Made by the repository; never shown.
@override final  String id;
/// The name the person gave it. Never blank, at most
/// [savedFoodMaxTextChars], and no two saved foods share one
/// ([savedFoodNameKey]).
@override final  String name;
/// Calories for one portion, [foodItemMinKcal] to [foodItemMaxKcal].
@override final  int kcal;
/// When it was first saved, in UTC.
@override final  DateTime savedAt;
/// How much one portion is ("1 bowl"), or `null`.
@override final  String? amount;
/// Protein in grams, 0 to [foodItemMaxGrams], or `null` for none given.
@override final  double? proteinGrams;
/// Carbohydrates in grams, like [proteinGrams].
@override final  double? carbsGrams;
/// Fat in grams, like [proteinGrams].
@override final  double? fatGrams;
/// Whether the numbers came from an estimate the person confirmed: the
/// entries it logs say so too, as the first one did.
@override@JsonKey() final  bool estimated;

/// Create a copy of SavedFood
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SavedFoodCopyWith<_SavedFood> get copyWith => __$SavedFoodCopyWithImpl<_SavedFood>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SavedFood&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.kcal, kcal) || other.kcal == kcal)&&(identical(other.savedAt, savedAt) || other.savedAt == savedAt)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.proteinGrams, proteinGrams) || other.proteinGrams == proteinGrams)&&(identical(other.carbsGrams, carbsGrams) || other.carbsGrams == carbsGrams)&&(identical(other.fatGrams, fatGrams) || other.fatGrams == fatGrams)&&(identical(other.estimated, estimated) || other.estimated == estimated));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,kcal,savedAt,amount,proteinGrams,carbsGrams,fatGrams,estimated);
}

@override
String toString() {
    return 'SavedFood(id: $id, name: $name, kcal: $kcal, savedAt: $savedAt, amount: $amount, proteinGrams: $proteinGrams, carbsGrams: $carbsGrams, fatGrams: $fatGrams, estimated: $estimated)';
}


}

/// @nodoc
abstract mixin class _$SavedFoodCopyWith<$Res> implements $SavedFoodCopyWith<$Res> {
  factory _$SavedFoodCopyWith(_SavedFood value, $Res Function(_SavedFood) _then) = __$SavedFoodCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, int kcal, DateTime savedAt, String? amount, double? proteinGrams, double? carbsGrams, double? fatGrams, bool estimated
});




}
/// @nodoc
class __$SavedFoodCopyWithImpl<$Res>
    implements _$SavedFoodCopyWith<$Res> {
  __$SavedFoodCopyWithImpl(this._self, this._then);

  final _SavedFood _self;
  final $Res Function(_SavedFood) _then;

/// Create a copy of SavedFood
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? kcal = null,Object? savedAt = null,Object? amount = freezed,Object? proteinGrams = freezed,Object? carbsGrams = freezed,Object? fatGrams = freezed,Object? estimated = null,}) {
  return _then(_SavedFood(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kcal: null == kcal ? _self.kcal : kcal // ignore: cast_nullable_to_non_nullable
as int,savedAt: null == savedAt ? _self.savedAt : savedAt // ignore: cast_nullable_to_non_nullable
as DateTime,amount: freezed == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String?,proteinGrams: freezed == proteinGrams ? _self.proteinGrams : proteinGrams // ignore: cast_nullable_to_non_nullable
as double?,carbsGrams: freezed == carbsGrams ? _self.carbsGrams : carbsGrams // ignore: cast_nullable_to_non_nullable
as double?,fatGrams: freezed == fatGrams ? _self.fatGrams : fatGrams // ignore: cast_nullable_to_non_nullable
as double?,estimated: null == estimated ? _self.estimated : estimated // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
