// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'food_search.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$FoodSearchHit {

/// Its barcode, to look it up by.
 String get code;/// Its name, or `null`.
 String? get name;/// Its first brand, or `null`.
 String? get brand;/// Calories per 100 g (100 mL for a drink), or `null`.
 double? get kcalPer100;/// Calories per serving, as recorded, or `null`.
 double? get kcalPerServing;/// The serving as recorded ("1 container (150 g)"), or `null`.
 String? get servingSize;
/// Create a copy of FoodSearchHit
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FoodSearchHitCopyWith<FoodSearchHit> get copyWith => _$FoodSearchHitCopyWithImpl<FoodSearchHit>(this as FoodSearchHit, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as FoodSearchHit;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FoodSearchHit&&(identical(other.code, _this.code) || other.code == _this.code)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.brand, _this.brand) || other.brand == _this.brand)&&(identical(other.kcalPer100, _this.kcalPer100) || other.kcalPer100 == _this.kcalPer100)&&(identical(other.kcalPerServing, _this.kcalPerServing) || other.kcalPerServing == _this.kcalPerServing)&&(identical(other.servingSize, _this.servingSize) || other.servingSize == _this.servingSize));
}


@override
int get hashCode {
  final _this = this as FoodSearchHit;
  return Object.hash(runtimeType,_this.code,_this.name,_this.brand,_this.kcalPer100,_this.kcalPerServing,_this.servingSize);
}

@override
String toString() {
  final _this = this as FoodSearchHit;
  return 'FoodSearchHit(code: ${_this.code}, name: ${_this.name}, brand: ${_this.brand}, kcalPer100: ${_this.kcalPer100}, kcalPerServing: ${_this.kcalPerServing}, servingSize: ${_this.servingSize})';
}


}

/// @nodoc
abstract mixin class $FoodSearchHitCopyWith<$Res>  {
  factory $FoodSearchHitCopyWith(FoodSearchHit value, $Res Function(FoodSearchHit) _then) = _$FoodSearchHitCopyWithImpl;
@useResult
$Res call({
 String code, String? name, String? brand, double? kcalPer100, double? kcalPerServing, String? servingSize
});




}
/// @nodoc
class _$FoodSearchHitCopyWithImpl<$Res>
    implements $FoodSearchHitCopyWith<$Res> {
  _$FoodSearchHitCopyWithImpl(this._self, this._then);

  final FoodSearchHit _self;
  final $Res Function(FoodSearchHit) _then;

/// Create a copy of FoodSearchHit
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? name = freezed,Object? brand = freezed,Object? kcalPer100 = freezed,Object? kcalPerServing = freezed,Object? servingSize = freezed,}) {
  return _then(FoodSearchHit(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,brand: freezed == brand ? _self.brand : brand // ignore: cast_nullable_to_non_nullable
as String?,kcalPer100: freezed == kcalPer100 ? _self.kcalPer100 : kcalPer100 // ignore: cast_nullable_to_non_nullable
as double?,kcalPerServing: freezed == kcalPerServing ? _self.kcalPerServing : kcalPerServing // ignore: cast_nullable_to_non_nullable
as double?,servingSize: freezed == servingSize ? _self.servingSize : servingSize // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [FoodSearchHit].
extension FoodSearchHitPatterns on FoodSearchHit {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FoodSearchHit value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FoodSearchHit() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FoodSearchHit value)  $default,){
final _that = this;
switch (_that) {
case _FoodSearchHit():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FoodSearchHit value)?  $default,){
final _that = this;
switch (_that) {
case _FoodSearchHit() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String code,  String? name,  String? brand,  double? kcalPer100,  double? kcalPerServing,  String? servingSize)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FoodSearchHit() when $default != null:
return $default(_that.code,_that.name,_that.brand,_that.kcalPer100,_that.kcalPerServing,_that.servingSize);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String code,  String? name,  String? brand,  double? kcalPer100,  double? kcalPerServing,  String? servingSize)  $default,) {final _that = this;
switch (_that) {
case _FoodSearchHit():
return $default(_that.code,_that.name,_that.brand,_that.kcalPer100,_that.kcalPerServing,_that.servingSize);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String code,  String? name,  String? brand,  double? kcalPer100,  double? kcalPerServing,  String? servingSize)?  $default,) {final _that = this;
switch (_that) {
case _FoodSearchHit() when $default != null:
return $default(_that.code,_that.name,_that.brand,_that.kcalPer100,_that.kcalPerServing,_that.servingSize);case _:
  return null;

}
}

}

/// @nodoc


class _FoodSearchHit extends FoodSearchHit {
  const _FoodSearchHit({required this.code, this.name, this.brand, this.kcalPer100, this.kcalPerServing, this.servingSize}): super._();
  

/// Its barcode, to look it up by.
@override final  String code;
/// Its name, or `null`.
@override final  String? name;
/// Its first brand, or `null`.
@override final  String? brand;
/// Calories per 100 g (100 mL for a drink), or `null`.
@override final  double? kcalPer100;
/// Calories per serving, as recorded, or `null`.
@override final  double? kcalPerServing;
/// The serving as recorded ("1 container (150 g)"), or `null`.
@override final  String? servingSize;

/// Create a copy of FoodSearchHit
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FoodSearchHitCopyWith<_FoodSearchHit> get copyWith => __$FoodSearchHitCopyWithImpl<_FoodSearchHit>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FoodSearchHit&&(identical(other.code, code) || other.code == code)&&(identical(other.name, name) || other.name == name)&&(identical(other.brand, brand) || other.brand == brand)&&(identical(other.kcalPer100, kcalPer100) || other.kcalPer100 == kcalPer100)&&(identical(other.kcalPerServing, kcalPerServing) || other.kcalPerServing == kcalPerServing)&&(identical(other.servingSize, servingSize) || other.servingSize == servingSize));
}


@override
int get hashCode {
    return Object.hash(runtimeType,code,name,brand,kcalPer100,kcalPerServing,servingSize);
}

@override
String toString() {
    return 'FoodSearchHit(code: $code, name: $name, brand: $brand, kcalPer100: $kcalPer100, kcalPerServing: $kcalPerServing, servingSize: $servingSize)';
}


}

/// @nodoc
abstract mixin class _$FoodSearchHitCopyWith<$Res> implements $FoodSearchHitCopyWith<$Res> {
  factory _$FoodSearchHitCopyWith(_FoodSearchHit value, $Res Function(_FoodSearchHit) _then) = __$FoodSearchHitCopyWithImpl;
@override @useResult
$Res call({
 String code, String? name, String? brand, double? kcalPer100, double? kcalPerServing, String? servingSize
});




}
/// @nodoc
class __$FoodSearchHitCopyWithImpl<$Res>
    implements _$FoodSearchHitCopyWith<$Res> {
  __$FoodSearchHitCopyWithImpl(this._self, this._then);

  final _FoodSearchHit _self;
  final $Res Function(_FoodSearchHit) _then;

/// Create a copy of FoodSearchHit
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,Object? name = freezed,Object? brand = freezed,Object? kcalPer100 = freezed,Object? kcalPerServing = freezed,Object? servingSize = freezed,}) {
  return _then(_FoodSearchHit(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,brand: freezed == brand ? _self.brand : brand // ignore: cast_nullable_to_non_nullable
as String?,kcalPer100: freezed == kcalPer100 ? _self.kcalPer100 : kcalPer100 // ignore: cast_nullable_to_non_nullable
as double?,kcalPerServing: freezed == kcalPerServing ? _self.kcalPerServing : kcalPerServing // ignore: cast_nullable_to_non_nullable
as double?,servingSize: freezed == servingSize ? _self.servingSize : servingSize // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
