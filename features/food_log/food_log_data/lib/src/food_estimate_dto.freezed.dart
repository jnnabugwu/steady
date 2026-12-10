// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'food_estimate_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$FoodEstimateItemDto {

 String? get name; String? get amount; num? get kcal; num? get proteinG; num? get carbsG; num? get fatG;@JsonKey(unknownEnumValue: FoodConfidenceDto.low) FoodConfidenceDto get confidence;
/// Create a copy of FoodEstimateItemDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FoodEstimateItemDtoCopyWith<FoodEstimateItemDto> get copyWith => _$FoodEstimateItemDtoCopyWithImpl<FoodEstimateItemDto>(this as FoodEstimateItemDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as FoodEstimateItemDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FoodEstimateItemDto&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.amount, _this.amount) || other.amount == _this.amount)&&(identical(other.kcal, _this.kcal) || other.kcal == _this.kcal)&&(identical(other.proteinG, _this.proteinG) || other.proteinG == _this.proteinG)&&(identical(other.carbsG, _this.carbsG) || other.carbsG == _this.carbsG)&&(identical(other.fatG, _this.fatG) || other.fatG == _this.fatG)&&(identical(other.confidence, _this.confidence) || other.confidence == _this.confidence));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as FoodEstimateItemDto;
  return Object.hash(runtimeType,_this.name,_this.amount,_this.kcal,_this.proteinG,_this.carbsG,_this.fatG,_this.confidence);
}

@override
String toString() {
  final _this = this as FoodEstimateItemDto;
  return 'FoodEstimateItemDto(name: ${_this.name}, amount: ${_this.amount}, kcal: ${_this.kcal}, proteinG: ${_this.proteinG}, carbsG: ${_this.carbsG}, fatG: ${_this.fatG}, confidence: ${_this.confidence})';
}


}

/// @nodoc
abstract mixin class $FoodEstimateItemDtoCopyWith<$Res>  {
  factory $FoodEstimateItemDtoCopyWith(FoodEstimateItemDto value, $Res Function(FoodEstimateItemDto) _then) = _$FoodEstimateItemDtoCopyWithImpl;
@useResult
$Res call({
 String? name, String? amount, num? kcal, num? proteinG, num? carbsG, num? fatG,@JsonKey(unknownEnumValue: FoodConfidenceDto.low) FoodConfidenceDto confidence
});




}
/// @nodoc
class _$FoodEstimateItemDtoCopyWithImpl<$Res>
    implements $FoodEstimateItemDtoCopyWith<$Res> {
  _$FoodEstimateItemDtoCopyWithImpl(this._self, this._then);

  final FoodEstimateItemDto _self;
  final $Res Function(FoodEstimateItemDto) _then;

/// Create a copy of FoodEstimateItemDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = freezed,Object? amount = freezed,Object? kcal = freezed,Object? proteinG = freezed,Object? carbsG = freezed,Object? fatG = freezed,Object? confidence = null,}) {
  return _then(FoodEstimateItemDto(
name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,amount: freezed == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String?,kcal: freezed == kcal ? _self.kcal : kcal // ignore: cast_nullable_to_non_nullable
as num?,proteinG: freezed == proteinG ? _self.proteinG : proteinG // ignore: cast_nullable_to_non_nullable
as num?,carbsG: freezed == carbsG ? _self.carbsG : carbsG // ignore: cast_nullable_to_non_nullable
as num?,fatG: freezed == fatG ? _self.fatG : fatG // ignore: cast_nullable_to_non_nullable
as num?,confidence: null == confidence ? _self.confidence : confidence // ignore: cast_nullable_to_non_nullable
as FoodConfidenceDto,
  ));
}

}


/// Adds pattern-matching-related methods to [FoodEstimateItemDto].
extension FoodEstimateItemDtoPatterns on FoodEstimateItemDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FoodEstimateItemDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FoodEstimateItemDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FoodEstimateItemDto value)  $default,){
final _that = this;
switch (_that) {
case _FoodEstimateItemDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FoodEstimateItemDto value)?  $default,){
final _that = this;
switch (_that) {
case _FoodEstimateItemDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? name,  String? amount,  num? kcal,  num? proteinG,  num? carbsG,  num? fatG, @JsonKey(unknownEnumValue: FoodConfidenceDto.low)  FoodConfidenceDto confidence)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FoodEstimateItemDto() when $default != null:
return $default(_that.name,_that.amount,_that.kcal,_that.proteinG,_that.carbsG,_that.fatG,_that.confidence);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? name,  String? amount,  num? kcal,  num? proteinG,  num? carbsG,  num? fatG, @JsonKey(unknownEnumValue: FoodConfidenceDto.low)  FoodConfidenceDto confidence)  $default,) {final _that = this;
switch (_that) {
case _FoodEstimateItemDto():
return $default(_that.name,_that.amount,_that.kcal,_that.proteinG,_that.carbsG,_that.fatG,_that.confidence);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? name,  String? amount,  num? kcal,  num? proteinG,  num? carbsG,  num? fatG, @JsonKey(unknownEnumValue: FoodConfidenceDto.low)  FoodConfidenceDto confidence)?  $default,) {final _that = this;
switch (_that) {
case _FoodEstimateItemDto() when $default != null:
return $default(_that.name,_that.amount,_that.kcal,_that.proteinG,_that.carbsG,_that.fatG,_that.confidence);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable(createToJson: false)

class _FoodEstimateItemDto extends FoodEstimateItemDto {
  const _FoodEstimateItemDto({this.name, this.amount, this.kcal, this.proteinG, this.carbsG, this.fatG, @JsonKey(unknownEnumValue: FoodConfidenceDto.low) this.confidence = FoodConfidenceDto.low}): super._();
  factory _FoodEstimateItemDto.fromJson(Map<String, dynamic> json) => _$FoodEstimateItemDtoFromJson(json);

@override final  String? name;
@override final  String? amount;
@override final  num? kcal;
@override final  num? proteinG;
@override final  num? carbsG;
@override final  num? fatG;
@override@JsonKey(unknownEnumValue: FoodConfidenceDto.low) final  FoodConfidenceDto confidence;

/// Create a copy of FoodEstimateItemDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FoodEstimateItemDtoCopyWith<_FoodEstimateItemDto> get copyWith => __$FoodEstimateItemDtoCopyWithImpl<_FoodEstimateItemDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FoodEstimateItemDto&&(identical(other.name, name) || other.name == name)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.kcal, kcal) || other.kcal == kcal)&&(identical(other.proteinG, proteinG) || other.proteinG == proteinG)&&(identical(other.carbsG, carbsG) || other.carbsG == carbsG)&&(identical(other.fatG, fatG) || other.fatG == fatG)&&(identical(other.confidence, confidence) || other.confidence == confidence));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,amount,kcal,proteinG,carbsG,fatG,confidence);
}

@override
String toString() {
    return 'FoodEstimateItemDto(name: $name, amount: $amount, kcal: $kcal, proteinG: $proteinG, carbsG: $carbsG, fatG: $fatG, confidence: $confidence)';
}


}

/// @nodoc
abstract mixin class _$FoodEstimateItemDtoCopyWith<$Res> implements $FoodEstimateItemDtoCopyWith<$Res> {
  factory _$FoodEstimateItemDtoCopyWith(_FoodEstimateItemDto value, $Res Function(_FoodEstimateItemDto) _then) = __$FoodEstimateItemDtoCopyWithImpl;
@override @useResult
$Res call({
 String? name, String? amount, num? kcal, num? proteinG, num? carbsG, num? fatG,@JsonKey(unknownEnumValue: FoodConfidenceDto.low) FoodConfidenceDto confidence
});




}
/// @nodoc
class __$FoodEstimateItemDtoCopyWithImpl<$Res>
    implements _$FoodEstimateItemDtoCopyWith<$Res> {
  __$FoodEstimateItemDtoCopyWithImpl(this._self, this._then);

  final _FoodEstimateItemDto _self;
  final $Res Function(_FoodEstimateItemDto) _then;

/// Create a copy of FoodEstimateItemDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = freezed,Object? amount = freezed,Object? kcal = freezed,Object? proteinG = freezed,Object? carbsG = freezed,Object? fatG = freezed,Object? confidence = null,}) {
  return _then(_FoodEstimateItemDto(
name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,amount: freezed == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String?,kcal: freezed == kcal ? _self.kcal : kcal // ignore: cast_nullable_to_non_nullable
as num?,proteinG: freezed == proteinG ? _self.proteinG : proteinG // ignore: cast_nullable_to_non_nullable
as num?,carbsG: freezed == carbsG ? _self.carbsG : carbsG // ignore: cast_nullable_to_non_nullable
as num?,fatG: freezed == fatG ? _self.fatG : fatG // ignore: cast_nullable_to_non_nullable
as num?,confidence: null == confidence ? _self.confidence : confidence // ignore: cast_nullable_to_non_nullable
as FoodConfidenceDto,
  ));
}


}


/// @nodoc
mixin _$FoodEstimateResponseDto {

@JsonKey(fromJson: _itemsFromJson) List<FoodEstimateItemDto> get items; bool get notFood;
/// Create a copy of FoodEstimateResponseDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FoodEstimateResponseDtoCopyWith<FoodEstimateResponseDto> get copyWith => _$FoodEstimateResponseDtoCopyWithImpl<FoodEstimateResponseDto>(this as FoodEstimateResponseDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as FoodEstimateResponseDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FoodEstimateResponseDto&&const DeepCollectionEquality().equals(other.items, _this.items)&&(identical(other.notFood, _this.notFood) || other.notFood == _this.notFood));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as FoodEstimateResponseDto;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.items),_this.notFood);
}

@override
String toString() {
  final _this = this as FoodEstimateResponseDto;
  return 'FoodEstimateResponseDto(items: ${_this.items}, notFood: ${_this.notFood})';
}


}

/// @nodoc
abstract mixin class $FoodEstimateResponseDtoCopyWith<$Res>  {
  factory $FoodEstimateResponseDtoCopyWith(FoodEstimateResponseDto value, $Res Function(FoodEstimateResponseDto) _then) = _$FoodEstimateResponseDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(fromJson: _itemsFromJson) List<FoodEstimateItemDto> items, bool notFood
});




}
/// @nodoc
class _$FoodEstimateResponseDtoCopyWithImpl<$Res>
    implements $FoodEstimateResponseDtoCopyWith<$Res> {
  _$FoodEstimateResponseDtoCopyWithImpl(this._self, this._then);

  final FoodEstimateResponseDto _self;
  final $Res Function(FoodEstimateResponseDto) _then;

/// Create a copy of FoodEstimateResponseDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? items = null,Object? notFood = null,}) {
  return _then(FoodEstimateResponseDto(
items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<FoodEstimateItemDto>,notFood: null == notFood ? _self.notFood : notFood // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [FoodEstimateResponseDto].
extension FoodEstimateResponseDtoPatterns on FoodEstimateResponseDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FoodEstimateResponseDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FoodEstimateResponseDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FoodEstimateResponseDto value)  $default,){
final _that = this;
switch (_that) {
case _FoodEstimateResponseDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FoodEstimateResponseDto value)?  $default,){
final _that = this;
switch (_that) {
case _FoodEstimateResponseDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(fromJson: _itemsFromJson)  List<FoodEstimateItemDto> items,  bool notFood)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FoodEstimateResponseDto() when $default != null:
return $default(_that.items,_that.notFood);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(fromJson: _itemsFromJson)  List<FoodEstimateItemDto> items,  bool notFood)  $default,) {final _that = this;
switch (_that) {
case _FoodEstimateResponseDto():
return $default(_that.items,_that.notFood);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(fromJson: _itemsFromJson)  List<FoodEstimateItemDto> items,  bool notFood)?  $default,) {final _that = this;
switch (_that) {
case _FoodEstimateResponseDto() when $default != null:
return $default(_that.items,_that.notFood);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable(createToJson: false)

class _FoodEstimateResponseDto extends FoodEstimateResponseDto {
  const _FoodEstimateResponseDto({@JsonKey(fromJson: _itemsFromJson)  List<FoodEstimateItemDto> items = const <FoodEstimateItemDto>[], this.notFood = false}): _items = items,super._();
  factory _FoodEstimateResponseDto.fromJson(Map<String, dynamic> json) => _$FoodEstimateResponseDtoFromJson(json);

 final  List<FoodEstimateItemDto> _items;
@override@JsonKey(fromJson: _itemsFromJson) List<FoodEstimateItemDto> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

@override@JsonKey() final  bool notFood;

/// Create a copy of FoodEstimateResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FoodEstimateResponseDtoCopyWith<_FoodEstimateResponseDto> get copyWith => __$FoodEstimateResponseDtoCopyWithImpl<_FoodEstimateResponseDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FoodEstimateResponseDto&&const DeepCollectionEquality().equals(other.items, _items)&&(identical(other.notFood, notFood) || other.notFood == notFood));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_items),notFood);
}

@override
String toString() {
    return 'FoodEstimateResponseDto(items: $items, notFood: $notFood)';
}


}

/// @nodoc
abstract mixin class _$FoodEstimateResponseDtoCopyWith<$Res> implements $FoodEstimateResponseDtoCopyWith<$Res> {
  factory _$FoodEstimateResponseDtoCopyWith(_FoodEstimateResponseDto value, $Res Function(_FoodEstimateResponseDto) _then) = __$FoodEstimateResponseDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(fromJson: _itemsFromJson) List<FoodEstimateItemDto> items, bool notFood
});




}
/// @nodoc
class __$FoodEstimateResponseDtoCopyWithImpl<$Res>
    implements _$FoodEstimateResponseDtoCopyWith<$Res> {
  __$FoodEstimateResponseDtoCopyWithImpl(this._self, this._then);

  final _FoodEstimateResponseDto _self;
  final $Res Function(_FoodEstimateResponseDto) _then;

/// Create a copy of FoodEstimateResponseDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? items = null,Object? notFood = null,}) {
  return _then(_FoodEstimateResponseDto(
items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<FoodEstimateItemDto>,notFood: null == notFood ? _self.notFood : notFood // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
