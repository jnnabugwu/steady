// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'health_day_totals.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$HealthDayTotals {

/// The day, at local midnight.
 DateTime get date;/// Summed `stepCount`.
 int? get steps;/// Summed `activeEnergyBurned`, rounded to whole kcal.
 int? get caloriesBurnedActive;/// Summed `basalEnergyBurned`, rounded to whole kcal.
 int? get caloriesBurnedBasal;/// The day's most recent `bodyMass` reading, in kilograms. Not a sum,
/// and not smoothed: see `weightTrendKg` for the trend.
 double? get weightKg;/// Summed `dietaryEnergyConsumed` from every source but Steady, rounded
/// to whole kcal: what another app (Cal AI, for one) logged as eaten
/// that day (#138). Health's own total for those sources, merged the way
/// the Health app merges them.
 int? get caloriesEatenOther;/// Summed `dietaryEnergyConsumed` that Steady wrote itself (the food
/// logged in Steady), rounded to whole kcal.
 int? get caloriesEatenSteady;/// Summed `dietaryProtein` from every source but Steady, in grams.
 double? get proteinGramsOther;/// Summed `dietaryProtein` that Steady wrote, in grams.
 double? get proteinGramsSteady;/// Summed `dietaryCarbohydrates` from every source but Steady, in grams.
 double? get carbsGramsOther;/// Summed `dietaryCarbohydrates` that Steady wrote, in grams.
 double? get carbsGramsSteady;/// Summed `dietaryFatTotal` from every source but Steady, in grams.
 double? get fatGramsOther;/// Summed `dietaryFatTotal` that Steady wrote, in grams.
 double? get fatGramsSteady;
/// Create a copy of HealthDayTotals
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HealthDayTotalsCopyWith<HealthDayTotals> get copyWith => _$HealthDayTotalsCopyWithImpl<HealthDayTotals>(this as HealthDayTotals, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as HealthDayTotals;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HealthDayTotals&&(identical(other.date, _this.date) || other.date == _this.date)&&(identical(other.steps, _this.steps) || other.steps == _this.steps)&&(identical(other.caloriesBurnedActive, _this.caloriesBurnedActive) || other.caloriesBurnedActive == _this.caloriesBurnedActive)&&(identical(other.caloriesBurnedBasal, _this.caloriesBurnedBasal) || other.caloriesBurnedBasal == _this.caloriesBurnedBasal)&&(identical(other.weightKg, _this.weightKg) || other.weightKg == _this.weightKg)&&(identical(other.caloriesEatenOther, _this.caloriesEatenOther) || other.caloriesEatenOther == _this.caloriesEatenOther)&&(identical(other.caloriesEatenSteady, _this.caloriesEatenSteady) || other.caloriesEatenSteady == _this.caloriesEatenSteady)&&(identical(other.proteinGramsOther, _this.proteinGramsOther) || other.proteinGramsOther == _this.proteinGramsOther)&&(identical(other.proteinGramsSteady, _this.proteinGramsSteady) || other.proteinGramsSteady == _this.proteinGramsSteady)&&(identical(other.carbsGramsOther, _this.carbsGramsOther) || other.carbsGramsOther == _this.carbsGramsOther)&&(identical(other.carbsGramsSteady, _this.carbsGramsSteady) || other.carbsGramsSteady == _this.carbsGramsSteady)&&(identical(other.fatGramsOther, _this.fatGramsOther) || other.fatGramsOther == _this.fatGramsOther)&&(identical(other.fatGramsSteady, _this.fatGramsSteady) || other.fatGramsSteady == _this.fatGramsSteady));
}


@override
int get hashCode {
  final _this = this as HealthDayTotals;
  return Object.hash(runtimeType,_this.date,_this.steps,_this.caloriesBurnedActive,_this.caloriesBurnedBasal,_this.weightKg,_this.caloriesEatenOther,_this.caloriesEatenSteady,_this.proteinGramsOther,_this.proteinGramsSteady,_this.carbsGramsOther,_this.carbsGramsSteady,_this.fatGramsOther,_this.fatGramsSteady);
}

@override
String toString() {
  final _this = this as HealthDayTotals;
  return 'HealthDayTotals(date: ${_this.date}, steps: ${_this.steps}, caloriesBurnedActive: ${_this.caloriesBurnedActive}, caloriesBurnedBasal: ${_this.caloriesBurnedBasal}, weightKg: ${_this.weightKg}, caloriesEatenOther: ${_this.caloriesEatenOther}, caloriesEatenSteady: ${_this.caloriesEatenSteady}, proteinGramsOther: ${_this.proteinGramsOther}, proteinGramsSteady: ${_this.proteinGramsSteady}, carbsGramsOther: ${_this.carbsGramsOther}, carbsGramsSteady: ${_this.carbsGramsSteady}, fatGramsOther: ${_this.fatGramsOther}, fatGramsSteady: ${_this.fatGramsSteady})';
}


}

/// @nodoc
abstract mixin class $HealthDayTotalsCopyWith<$Res>  {
  factory $HealthDayTotalsCopyWith(HealthDayTotals value, $Res Function(HealthDayTotals) _then) = _$HealthDayTotalsCopyWithImpl;
@useResult
$Res call({
 DateTime date, int? steps, int? caloriesBurnedActive, int? caloriesBurnedBasal, double? weightKg, int? caloriesEatenOther, int? caloriesEatenSteady, double? proteinGramsOther, double? proteinGramsSteady, double? carbsGramsOther, double? carbsGramsSteady, double? fatGramsOther, double? fatGramsSteady
});




}
/// @nodoc
class _$HealthDayTotalsCopyWithImpl<$Res>
    implements $HealthDayTotalsCopyWith<$Res> {
  _$HealthDayTotalsCopyWithImpl(this._self, this._then);

  final HealthDayTotals _self;
  final $Res Function(HealthDayTotals) _then;

/// Create a copy of HealthDayTotals
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? date = null,Object? steps = freezed,Object? caloriesBurnedActive = freezed,Object? caloriesBurnedBasal = freezed,Object? weightKg = freezed,Object? caloriesEatenOther = freezed,Object? caloriesEatenSteady = freezed,Object? proteinGramsOther = freezed,Object? proteinGramsSteady = freezed,Object? carbsGramsOther = freezed,Object? carbsGramsSteady = freezed,Object? fatGramsOther = freezed,Object? fatGramsSteady = freezed,}) {
  return _then(HealthDayTotals(
date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,steps: freezed == steps ? _self.steps : steps // ignore: cast_nullable_to_non_nullable
as int?,caloriesBurnedActive: freezed == caloriesBurnedActive ? _self.caloriesBurnedActive : caloriesBurnedActive // ignore: cast_nullable_to_non_nullable
as int?,caloriesBurnedBasal: freezed == caloriesBurnedBasal ? _self.caloriesBurnedBasal : caloriesBurnedBasal // ignore: cast_nullable_to_non_nullable
as int?,weightKg: freezed == weightKg ? _self.weightKg : weightKg // ignore: cast_nullable_to_non_nullable
as double?,caloriesEatenOther: freezed == caloriesEatenOther ? _self.caloriesEatenOther : caloriesEatenOther // ignore: cast_nullable_to_non_nullable
as int?,caloriesEatenSteady: freezed == caloriesEatenSteady ? _self.caloriesEatenSteady : caloriesEatenSteady // ignore: cast_nullable_to_non_nullable
as int?,proteinGramsOther: freezed == proteinGramsOther ? _self.proteinGramsOther : proteinGramsOther // ignore: cast_nullable_to_non_nullable
as double?,proteinGramsSteady: freezed == proteinGramsSteady ? _self.proteinGramsSteady : proteinGramsSteady // ignore: cast_nullable_to_non_nullable
as double?,carbsGramsOther: freezed == carbsGramsOther ? _self.carbsGramsOther : carbsGramsOther // ignore: cast_nullable_to_non_nullable
as double?,carbsGramsSteady: freezed == carbsGramsSteady ? _self.carbsGramsSteady : carbsGramsSteady // ignore: cast_nullable_to_non_nullable
as double?,fatGramsOther: freezed == fatGramsOther ? _self.fatGramsOther : fatGramsOther // ignore: cast_nullable_to_non_nullable
as double?,fatGramsSteady: freezed == fatGramsSteady ? _self.fatGramsSteady : fatGramsSteady // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}

}


/// Adds pattern-matching-related methods to [HealthDayTotals].
extension HealthDayTotalsPatterns on HealthDayTotals {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HealthDayTotals value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HealthDayTotals() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HealthDayTotals value)  $default,){
final _that = this;
switch (_that) {
case _HealthDayTotals():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HealthDayTotals value)?  $default,){
final _that = this;
switch (_that) {
case _HealthDayTotals() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime date,  int? steps,  int? caloriesBurnedActive,  int? caloriesBurnedBasal,  double? weightKg,  int? caloriesEatenOther,  int? caloriesEatenSteady,  double? proteinGramsOther,  double? proteinGramsSteady,  double? carbsGramsOther,  double? carbsGramsSteady,  double? fatGramsOther,  double? fatGramsSteady)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HealthDayTotals() when $default != null:
return $default(_that.date,_that.steps,_that.caloriesBurnedActive,_that.caloriesBurnedBasal,_that.weightKg,_that.caloriesEatenOther,_that.caloriesEatenSteady,_that.proteinGramsOther,_that.proteinGramsSteady,_that.carbsGramsOther,_that.carbsGramsSteady,_that.fatGramsOther,_that.fatGramsSteady);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime date,  int? steps,  int? caloriesBurnedActive,  int? caloriesBurnedBasal,  double? weightKg,  int? caloriesEatenOther,  int? caloriesEatenSteady,  double? proteinGramsOther,  double? proteinGramsSteady,  double? carbsGramsOther,  double? carbsGramsSteady,  double? fatGramsOther,  double? fatGramsSteady)  $default,) {final _that = this;
switch (_that) {
case _HealthDayTotals():
return $default(_that.date,_that.steps,_that.caloriesBurnedActive,_that.caloriesBurnedBasal,_that.weightKg,_that.caloriesEatenOther,_that.caloriesEatenSteady,_that.proteinGramsOther,_that.proteinGramsSteady,_that.carbsGramsOther,_that.carbsGramsSteady,_that.fatGramsOther,_that.fatGramsSteady);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime date,  int? steps,  int? caloriesBurnedActive,  int? caloriesBurnedBasal,  double? weightKg,  int? caloriesEatenOther,  int? caloriesEatenSteady,  double? proteinGramsOther,  double? proteinGramsSteady,  double? carbsGramsOther,  double? carbsGramsSteady,  double? fatGramsOther,  double? fatGramsSteady)?  $default,) {final _that = this;
switch (_that) {
case _HealthDayTotals() when $default != null:
return $default(_that.date,_that.steps,_that.caloriesBurnedActive,_that.caloriesBurnedBasal,_that.weightKg,_that.caloriesEatenOther,_that.caloriesEatenSteady,_that.proteinGramsOther,_that.proteinGramsSteady,_that.carbsGramsOther,_that.carbsGramsSteady,_that.fatGramsOther,_that.fatGramsSteady);case _:
  return null;

}
}

}

/// @nodoc


class _HealthDayTotals extends HealthDayTotals {
  const _HealthDayTotals({required this.date, this.steps, this.caloriesBurnedActive, this.caloriesBurnedBasal, this.weightKg, this.caloriesEatenOther, this.caloriesEatenSteady, this.proteinGramsOther, this.proteinGramsSteady, this.carbsGramsOther, this.carbsGramsSteady, this.fatGramsOther, this.fatGramsSteady}): super._();
  

/// The day, at local midnight.
@override final  DateTime date;
/// Summed `stepCount`.
@override final  int? steps;
/// Summed `activeEnergyBurned`, rounded to whole kcal.
@override final  int? caloriesBurnedActive;
/// Summed `basalEnergyBurned`, rounded to whole kcal.
@override final  int? caloriesBurnedBasal;
/// The day's most recent `bodyMass` reading, in kilograms. Not a sum,
/// and not smoothed: see `weightTrendKg` for the trend.
@override final  double? weightKg;
/// Summed `dietaryEnergyConsumed` from every source but Steady, rounded
/// to whole kcal: what another app (Cal AI, for one) logged as eaten
/// that day (#138). Health's own total for those sources, merged the way
/// the Health app merges them.
@override final  int? caloriesEatenOther;
/// Summed `dietaryEnergyConsumed` that Steady wrote itself (the food
/// logged in Steady), rounded to whole kcal.
@override final  int? caloriesEatenSteady;
/// Summed `dietaryProtein` from every source but Steady, in grams.
@override final  double? proteinGramsOther;
/// Summed `dietaryProtein` that Steady wrote, in grams.
@override final  double? proteinGramsSteady;
/// Summed `dietaryCarbohydrates` from every source but Steady, in grams.
@override final  double? carbsGramsOther;
/// Summed `dietaryCarbohydrates` that Steady wrote, in grams.
@override final  double? carbsGramsSteady;
/// Summed `dietaryFatTotal` from every source but Steady, in grams.
@override final  double? fatGramsOther;
/// Summed `dietaryFatTotal` that Steady wrote, in grams.
@override final  double? fatGramsSteady;

/// Create a copy of HealthDayTotals
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HealthDayTotalsCopyWith<_HealthDayTotals> get copyWith => __$HealthDayTotalsCopyWithImpl<_HealthDayTotals>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HealthDayTotals&&(identical(other.date, date) || other.date == date)&&(identical(other.steps, steps) || other.steps == steps)&&(identical(other.caloriesBurnedActive, caloriesBurnedActive) || other.caloriesBurnedActive == caloriesBurnedActive)&&(identical(other.caloriesBurnedBasal, caloriesBurnedBasal) || other.caloriesBurnedBasal == caloriesBurnedBasal)&&(identical(other.weightKg, weightKg) || other.weightKg == weightKg)&&(identical(other.caloriesEatenOther, caloriesEatenOther) || other.caloriesEatenOther == caloriesEatenOther)&&(identical(other.caloriesEatenSteady, caloriesEatenSteady) || other.caloriesEatenSteady == caloriesEatenSteady)&&(identical(other.proteinGramsOther, proteinGramsOther) || other.proteinGramsOther == proteinGramsOther)&&(identical(other.proteinGramsSteady, proteinGramsSteady) || other.proteinGramsSteady == proteinGramsSteady)&&(identical(other.carbsGramsOther, carbsGramsOther) || other.carbsGramsOther == carbsGramsOther)&&(identical(other.carbsGramsSteady, carbsGramsSteady) || other.carbsGramsSteady == carbsGramsSteady)&&(identical(other.fatGramsOther, fatGramsOther) || other.fatGramsOther == fatGramsOther)&&(identical(other.fatGramsSteady, fatGramsSteady) || other.fatGramsSteady == fatGramsSteady));
}


@override
int get hashCode {
    return Object.hash(runtimeType,date,steps,caloriesBurnedActive,caloriesBurnedBasal,weightKg,caloriesEatenOther,caloriesEatenSteady,proteinGramsOther,proteinGramsSteady,carbsGramsOther,carbsGramsSteady,fatGramsOther,fatGramsSteady);
}

@override
String toString() {
    return 'HealthDayTotals(date: $date, steps: $steps, caloriesBurnedActive: $caloriesBurnedActive, caloriesBurnedBasal: $caloriesBurnedBasal, weightKg: $weightKg, caloriesEatenOther: $caloriesEatenOther, caloriesEatenSteady: $caloriesEatenSteady, proteinGramsOther: $proteinGramsOther, proteinGramsSteady: $proteinGramsSteady, carbsGramsOther: $carbsGramsOther, carbsGramsSteady: $carbsGramsSteady, fatGramsOther: $fatGramsOther, fatGramsSteady: $fatGramsSteady)';
}


}

/// @nodoc
abstract mixin class _$HealthDayTotalsCopyWith<$Res> implements $HealthDayTotalsCopyWith<$Res> {
  factory _$HealthDayTotalsCopyWith(_HealthDayTotals value, $Res Function(_HealthDayTotals) _then) = __$HealthDayTotalsCopyWithImpl;
@override @useResult
$Res call({
 DateTime date, int? steps, int? caloriesBurnedActive, int? caloriesBurnedBasal, double? weightKg, int? caloriesEatenOther, int? caloriesEatenSteady, double? proteinGramsOther, double? proteinGramsSteady, double? carbsGramsOther, double? carbsGramsSteady, double? fatGramsOther, double? fatGramsSteady
});




}
/// @nodoc
class __$HealthDayTotalsCopyWithImpl<$Res>
    implements _$HealthDayTotalsCopyWith<$Res> {
  __$HealthDayTotalsCopyWithImpl(this._self, this._then);

  final _HealthDayTotals _self;
  final $Res Function(_HealthDayTotals) _then;

/// Create a copy of HealthDayTotals
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? date = null,Object? steps = freezed,Object? caloriesBurnedActive = freezed,Object? caloriesBurnedBasal = freezed,Object? weightKg = freezed,Object? caloriesEatenOther = freezed,Object? caloriesEatenSteady = freezed,Object? proteinGramsOther = freezed,Object? proteinGramsSteady = freezed,Object? carbsGramsOther = freezed,Object? carbsGramsSteady = freezed,Object? fatGramsOther = freezed,Object? fatGramsSteady = freezed,}) {
  return _then(_HealthDayTotals(
date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,steps: freezed == steps ? _self.steps : steps // ignore: cast_nullable_to_non_nullable
as int?,caloriesBurnedActive: freezed == caloriesBurnedActive ? _self.caloriesBurnedActive : caloriesBurnedActive // ignore: cast_nullable_to_non_nullable
as int?,caloriesBurnedBasal: freezed == caloriesBurnedBasal ? _self.caloriesBurnedBasal : caloriesBurnedBasal // ignore: cast_nullable_to_non_nullable
as int?,weightKg: freezed == weightKg ? _self.weightKg : weightKg // ignore: cast_nullable_to_non_nullable
as double?,caloriesEatenOther: freezed == caloriesEatenOther ? _self.caloriesEatenOther : caloriesEatenOther // ignore: cast_nullable_to_non_nullable
as int?,caloriesEatenSteady: freezed == caloriesEatenSteady ? _self.caloriesEatenSteady : caloriesEatenSteady // ignore: cast_nullable_to_non_nullable
as int?,proteinGramsOther: freezed == proteinGramsOther ? _self.proteinGramsOther : proteinGramsOther // ignore: cast_nullable_to_non_nullable
as double?,proteinGramsSteady: freezed == proteinGramsSteady ? _self.proteinGramsSteady : proteinGramsSteady // ignore: cast_nullable_to_non_nullable
as double?,carbsGramsOther: freezed == carbsGramsOther ? _self.carbsGramsOther : carbsGramsOther // ignore: cast_nullable_to_non_nullable
as double?,carbsGramsSteady: freezed == carbsGramsSteady ? _self.carbsGramsSteady : carbsGramsSteady // ignore: cast_nullable_to_non_nullable
as double?,fatGramsOther: freezed == fatGramsOther ? _self.fatGramsOther : fatGramsOther // ignore: cast_nullable_to_non_nullable
as double?,fatGramsSteady: freezed == fatGramsSteady ? _self.fatGramsSteady : fatGramsSteady // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}


}

// dart format on
