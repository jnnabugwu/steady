// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'nutrition_label.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$NutritionLabel {

/// Calories per serving, or `null` if it couldn't be read.
 int? get kcal;/// Protein per serving, in grams, or `null`.
 double? get proteinGrams;/// Total carbohydrate per serving, in grams, or `null`.
 double? get carbsGrams;/// Total fat per serving, in grams, or `null`.
 double? get fatGrams;/// The serving size as printed ("2/3 cup (55g)"), or `null`.
 String? get servingSize;/// Servings per container, or `null`.
 double? get servingsPerContainer;
/// Create a copy of NutritionLabel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NutritionLabelCopyWith<NutritionLabel> get copyWith => _$NutritionLabelCopyWithImpl<NutritionLabel>(this as NutritionLabel, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as NutritionLabel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NutritionLabel&&(identical(other.kcal, _this.kcal) || other.kcal == _this.kcal)&&(identical(other.proteinGrams, _this.proteinGrams) || other.proteinGrams == _this.proteinGrams)&&(identical(other.carbsGrams, _this.carbsGrams) || other.carbsGrams == _this.carbsGrams)&&(identical(other.fatGrams, _this.fatGrams) || other.fatGrams == _this.fatGrams)&&(identical(other.servingSize, _this.servingSize) || other.servingSize == _this.servingSize)&&(identical(other.servingsPerContainer, _this.servingsPerContainer) || other.servingsPerContainer == _this.servingsPerContainer));
}


@override
int get hashCode {
  final _this = this as NutritionLabel;
  return Object.hash(runtimeType,_this.kcal,_this.proteinGrams,_this.carbsGrams,_this.fatGrams,_this.servingSize,_this.servingsPerContainer);
}

@override
String toString() {
  final _this = this as NutritionLabel;
  return 'NutritionLabel(kcal: ${_this.kcal}, proteinGrams: ${_this.proteinGrams}, carbsGrams: ${_this.carbsGrams}, fatGrams: ${_this.fatGrams}, servingSize: ${_this.servingSize}, servingsPerContainer: ${_this.servingsPerContainer})';
}


}

/// @nodoc
abstract mixin class $NutritionLabelCopyWith<$Res>  {
  factory $NutritionLabelCopyWith(NutritionLabel value, $Res Function(NutritionLabel) _then) = _$NutritionLabelCopyWithImpl;
@useResult
$Res call({
 int? kcal, double? proteinGrams, double? carbsGrams, double? fatGrams, String? servingSize, double? servingsPerContainer
});




}
/// @nodoc
class _$NutritionLabelCopyWithImpl<$Res>
    implements $NutritionLabelCopyWith<$Res> {
  _$NutritionLabelCopyWithImpl(this._self, this._then);

  final NutritionLabel _self;
  final $Res Function(NutritionLabel) _then;

/// Create a copy of NutritionLabel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kcal = freezed,Object? proteinGrams = freezed,Object? carbsGrams = freezed,Object? fatGrams = freezed,Object? servingSize = freezed,Object? servingsPerContainer = freezed,}) {
  return _then(NutritionLabel(
kcal: freezed == kcal ? _self.kcal : kcal // ignore: cast_nullable_to_non_nullable
as int?,proteinGrams: freezed == proteinGrams ? _self.proteinGrams : proteinGrams // ignore: cast_nullable_to_non_nullable
as double?,carbsGrams: freezed == carbsGrams ? _self.carbsGrams : carbsGrams // ignore: cast_nullable_to_non_nullable
as double?,fatGrams: freezed == fatGrams ? _self.fatGrams : fatGrams // ignore: cast_nullable_to_non_nullable
as double?,servingSize: freezed == servingSize ? _self.servingSize : servingSize // ignore: cast_nullable_to_non_nullable
as String?,servingsPerContainer: freezed == servingsPerContainer ? _self.servingsPerContainer : servingsPerContainer // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}

}


/// Adds pattern-matching-related methods to [NutritionLabel].
extension NutritionLabelPatterns on NutritionLabel {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _NutritionLabel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _NutritionLabel() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _NutritionLabel value)  $default,){
final _that = this;
switch (_that) {
case _NutritionLabel():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _NutritionLabel value)?  $default,){
final _that = this;
switch (_that) {
case _NutritionLabel() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int? kcal,  double? proteinGrams,  double? carbsGrams,  double? fatGrams,  String? servingSize,  double? servingsPerContainer)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _NutritionLabel() when $default != null:
return $default(_that.kcal,_that.proteinGrams,_that.carbsGrams,_that.fatGrams,_that.servingSize,_that.servingsPerContainer);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int? kcal,  double? proteinGrams,  double? carbsGrams,  double? fatGrams,  String? servingSize,  double? servingsPerContainer)  $default,) {final _that = this;
switch (_that) {
case _NutritionLabel():
return $default(_that.kcal,_that.proteinGrams,_that.carbsGrams,_that.fatGrams,_that.servingSize,_that.servingsPerContainer);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int? kcal,  double? proteinGrams,  double? carbsGrams,  double? fatGrams,  String? servingSize,  double? servingsPerContainer)?  $default,) {final _that = this;
switch (_that) {
case _NutritionLabel() when $default != null:
return $default(_that.kcal,_that.proteinGrams,_that.carbsGrams,_that.fatGrams,_that.servingSize,_that.servingsPerContainer);case _:
  return null;

}
}

}

/// @nodoc


class _NutritionLabel extends NutritionLabel {
  const _NutritionLabel({this.kcal, this.proteinGrams, this.carbsGrams, this.fatGrams, this.servingSize, this.servingsPerContainer}): super._();
  

/// Calories per serving, or `null` if it couldn't be read.
@override final  int? kcal;
/// Protein per serving, in grams, or `null`.
@override final  double? proteinGrams;
/// Total carbohydrate per serving, in grams, or `null`.
@override final  double? carbsGrams;
/// Total fat per serving, in grams, or `null`.
@override final  double? fatGrams;
/// The serving size as printed ("2/3 cup (55g)"), or `null`.
@override final  String? servingSize;
/// Servings per container, or `null`.
@override final  double? servingsPerContainer;

/// Create a copy of NutritionLabel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NutritionLabelCopyWith<_NutritionLabel> get copyWith => __$NutritionLabelCopyWithImpl<_NutritionLabel>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NutritionLabel&&(identical(other.kcal, kcal) || other.kcal == kcal)&&(identical(other.proteinGrams, proteinGrams) || other.proteinGrams == proteinGrams)&&(identical(other.carbsGrams, carbsGrams) || other.carbsGrams == carbsGrams)&&(identical(other.fatGrams, fatGrams) || other.fatGrams == fatGrams)&&(identical(other.servingSize, servingSize) || other.servingSize == servingSize)&&(identical(other.servingsPerContainer, servingsPerContainer) || other.servingsPerContainer == servingsPerContainer));
}


@override
int get hashCode {
    return Object.hash(runtimeType,kcal,proteinGrams,carbsGrams,fatGrams,servingSize,servingsPerContainer);
}

@override
String toString() {
    return 'NutritionLabel(kcal: $kcal, proteinGrams: $proteinGrams, carbsGrams: $carbsGrams, fatGrams: $fatGrams, servingSize: $servingSize, servingsPerContainer: $servingsPerContainer)';
}


}

/// @nodoc
abstract mixin class _$NutritionLabelCopyWith<$Res> implements $NutritionLabelCopyWith<$Res> {
  factory _$NutritionLabelCopyWith(_NutritionLabel value, $Res Function(_NutritionLabel) _then) = __$NutritionLabelCopyWithImpl;
@override @useResult
$Res call({
 int? kcal, double? proteinGrams, double? carbsGrams, double? fatGrams, String? servingSize, double? servingsPerContainer
});




}
/// @nodoc
class __$NutritionLabelCopyWithImpl<$Res>
    implements _$NutritionLabelCopyWith<$Res> {
  __$NutritionLabelCopyWithImpl(this._self, this._then);

  final _NutritionLabel _self;
  final $Res Function(_NutritionLabel) _then;

/// Create a copy of NutritionLabel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kcal = freezed,Object? proteinGrams = freezed,Object? carbsGrams = freezed,Object? fatGrams = freezed,Object? servingSize = freezed,Object? servingsPerContainer = freezed,}) {
  return _then(_NutritionLabel(
kcal: freezed == kcal ? _self.kcal : kcal // ignore: cast_nullable_to_non_nullable
as int?,proteinGrams: freezed == proteinGrams ? _self.proteinGrams : proteinGrams // ignore: cast_nullable_to_non_nullable
as double?,carbsGrams: freezed == carbsGrams ? _self.carbsGrams : carbsGrams // ignore: cast_nullable_to_non_nullable
as double?,fatGrams: freezed == fatGrams ? _self.fatGrams : fatGrams // ignore: cast_nullable_to_non_nullable
as double?,servingSize: freezed == servingSize ? _self.servingSize : servingSize // ignore: cast_nullable_to_non_nullable
as String?,servingsPerContainer: freezed == servingsPerContainer ? _self.servingsPerContainer : servingsPerContainer // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}


}

// dart format on
