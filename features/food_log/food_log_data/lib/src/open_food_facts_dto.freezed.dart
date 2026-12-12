// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'open_food_facts_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$OpenFoodFactsReplyDto {

/// 1 when the product was found, 0 when it wasn't.
@JsonKey(fromJson: lenientNumber) double? get status;/// The product, when found.
 OpenFoodFactsProductDto? get product;
/// Create a copy of OpenFoodFactsReplyDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OpenFoodFactsReplyDtoCopyWith<OpenFoodFactsReplyDto> get copyWith => _$OpenFoodFactsReplyDtoCopyWithImpl<OpenFoodFactsReplyDto>(this as OpenFoodFactsReplyDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as OpenFoodFactsReplyDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OpenFoodFactsReplyDto&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.product, _this.product) || other.product == _this.product));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OpenFoodFactsReplyDto;
  return Object.hash(runtimeType,_this.status,_this.product);
}

@override
String toString() {
  final _this = this as OpenFoodFactsReplyDto;
  return 'OpenFoodFactsReplyDto(status: ${_this.status}, product: ${_this.product})';
}


}

/// @nodoc
abstract mixin class $OpenFoodFactsReplyDtoCopyWith<$Res>  {
  factory $OpenFoodFactsReplyDtoCopyWith(OpenFoodFactsReplyDto value, $Res Function(OpenFoodFactsReplyDto) _then) = _$OpenFoodFactsReplyDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(fromJson: lenientNumber) double? status, OpenFoodFactsProductDto? product
});


$OpenFoodFactsProductDtoCopyWith<$Res>? get product;

}
/// @nodoc
class _$OpenFoodFactsReplyDtoCopyWithImpl<$Res>
    implements $OpenFoodFactsReplyDtoCopyWith<$Res> {
  _$OpenFoodFactsReplyDtoCopyWithImpl(this._self, this._then);

  final OpenFoodFactsReplyDto _self;
  final $Res Function(OpenFoodFactsReplyDto) _then;

/// Create a copy of OpenFoodFactsReplyDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = freezed,Object? product = freezed,}) {
  return _then(OpenFoodFactsReplyDto(
status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as double?,product: freezed == product ? _self.product : product // ignore: cast_nullable_to_non_nullable
as OpenFoodFactsProductDto?,
  ));
}
/// Create a copy of OpenFoodFactsReplyDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$OpenFoodFactsProductDtoCopyWith<$Res>? get product {
    if (_self.product == null) {
    return null;
  }

  return $OpenFoodFactsProductDtoCopyWith<$Res>(_self.product!, (value) {
    return _then(_self.copyWith(product: value));
  });
}
}


/// Adds pattern-matching-related methods to [OpenFoodFactsReplyDto].
extension OpenFoodFactsReplyDtoPatterns on OpenFoodFactsReplyDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OpenFoodFactsReplyDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OpenFoodFactsReplyDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OpenFoodFactsReplyDto value)  $default,){
final _that = this;
switch (_that) {
case _OpenFoodFactsReplyDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OpenFoodFactsReplyDto value)?  $default,){
final _that = this;
switch (_that) {
case _OpenFoodFactsReplyDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(fromJson: lenientNumber)  double? status,  OpenFoodFactsProductDto? product)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OpenFoodFactsReplyDto() when $default != null:
return $default(_that.status,_that.product);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(fromJson: lenientNumber)  double? status,  OpenFoodFactsProductDto? product)  $default,) {final _that = this;
switch (_that) {
case _OpenFoodFactsReplyDto():
return $default(_that.status,_that.product);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(fromJson: lenientNumber)  double? status,  OpenFoodFactsProductDto? product)?  $default,) {final _that = this;
switch (_that) {
case _OpenFoodFactsReplyDto() when $default != null:
return $default(_that.status,_that.product);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable(createToJson: false)

class _OpenFoodFactsReplyDto implements OpenFoodFactsReplyDto {
  const _OpenFoodFactsReplyDto({@JsonKey(fromJson: lenientNumber) this.status, this.product});
  factory _OpenFoodFactsReplyDto.fromJson(Map<String, dynamic> json) => _$OpenFoodFactsReplyDtoFromJson(json);

/// 1 when the product was found, 0 when it wasn't.
@override@JsonKey(fromJson: lenientNumber) final  double? status;
/// The product, when found.
@override final  OpenFoodFactsProductDto? product;

/// Create a copy of OpenFoodFactsReplyDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OpenFoodFactsReplyDtoCopyWith<_OpenFoodFactsReplyDto> get copyWith => __$OpenFoodFactsReplyDtoCopyWithImpl<_OpenFoodFactsReplyDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OpenFoodFactsReplyDto&&(identical(other.status, status) || other.status == status)&&(identical(other.product, product) || other.product == product));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,status,product);
}

@override
String toString() {
    return 'OpenFoodFactsReplyDto(status: $status, product: $product)';
}


}

/// @nodoc
abstract mixin class _$OpenFoodFactsReplyDtoCopyWith<$Res> implements $OpenFoodFactsReplyDtoCopyWith<$Res> {
  factory _$OpenFoodFactsReplyDtoCopyWith(_OpenFoodFactsReplyDto value, $Res Function(_OpenFoodFactsReplyDto) _then) = __$OpenFoodFactsReplyDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(fromJson: lenientNumber) double? status, OpenFoodFactsProductDto? product
});


@override $OpenFoodFactsProductDtoCopyWith<$Res>? get product;

}
/// @nodoc
class __$OpenFoodFactsReplyDtoCopyWithImpl<$Res>
    implements _$OpenFoodFactsReplyDtoCopyWith<$Res> {
  __$OpenFoodFactsReplyDtoCopyWithImpl(this._self, this._then);

  final _OpenFoodFactsReplyDto _self;
  final $Res Function(_OpenFoodFactsReplyDto) _then;

/// Create a copy of OpenFoodFactsReplyDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = freezed,Object? product = freezed,}) {
  return _then(_OpenFoodFactsReplyDto(
status: freezed == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as double?,product: freezed == product ? _self.product : product // ignore: cast_nullable_to_non_nullable
as OpenFoodFactsProductDto?,
  ));
}

/// Create a copy of OpenFoodFactsReplyDto
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$OpenFoodFactsProductDtoCopyWith<$Res>? get product {
    if (_self.product == null) {
    return null;
  }

  return $OpenFoodFactsProductDtoCopyWith<$Res>(_self.product!, (value) {
    return _then(_self.copyWith(product: value));
  });
}
}


/// @nodoc
mixin _$OpenFoodFactsProductDto {

@JsonKey(name: 'product_name') String? get productName;@JsonKey(name: 'product_name_en') String? get productNameEn; String? get brands; Map<String, dynamic> get nutriments;@JsonKey(name: 'serving_size') String? get servingSize;@JsonKey(name: 'serving_quantity', fromJson: lenientNumber) double? get servingQuantity;@JsonKey(name: 'serving_quantity_unit') String? get servingQuantityUnit;@JsonKey(name: 'product_quantity', fromJson: lenientNumber) double? get productQuantity;@JsonKey(name: 'product_quantity_unit') String? get productQuantityUnit;
/// Create a copy of OpenFoodFactsProductDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OpenFoodFactsProductDtoCopyWith<OpenFoodFactsProductDto> get copyWith => _$OpenFoodFactsProductDtoCopyWithImpl<OpenFoodFactsProductDto>(this as OpenFoodFactsProductDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as OpenFoodFactsProductDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OpenFoodFactsProductDto&&(identical(other.productName, _this.productName) || other.productName == _this.productName)&&(identical(other.productNameEn, _this.productNameEn) || other.productNameEn == _this.productNameEn)&&(identical(other.brands, _this.brands) || other.brands == _this.brands)&&const DeepCollectionEquality().equals(other.nutriments, _this.nutriments)&&(identical(other.servingSize, _this.servingSize) || other.servingSize == _this.servingSize)&&(identical(other.servingQuantity, _this.servingQuantity) || other.servingQuantity == _this.servingQuantity)&&(identical(other.servingQuantityUnit, _this.servingQuantityUnit) || other.servingQuantityUnit == _this.servingQuantityUnit)&&(identical(other.productQuantity, _this.productQuantity) || other.productQuantity == _this.productQuantity)&&(identical(other.productQuantityUnit, _this.productQuantityUnit) || other.productQuantityUnit == _this.productQuantityUnit));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OpenFoodFactsProductDto;
  return Object.hash(runtimeType,_this.productName,_this.productNameEn,_this.brands,const DeepCollectionEquality().hash(_this.nutriments),_this.servingSize,_this.servingQuantity,_this.servingQuantityUnit,_this.productQuantity,_this.productQuantityUnit);
}

@override
String toString() {
  final _this = this as OpenFoodFactsProductDto;
  return 'OpenFoodFactsProductDto(productName: ${_this.productName}, productNameEn: ${_this.productNameEn}, brands: ${_this.brands}, nutriments: ${_this.nutriments}, servingSize: ${_this.servingSize}, servingQuantity: ${_this.servingQuantity}, servingQuantityUnit: ${_this.servingQuantityUnit}, productQuantity: ${_this.productQuantity}, productQuantityUnit: ${_this.productQuantityUnit})';
}


}

/// @nodoc
abstract mixin class $OpenFoodFactsProductDtoCopyWith<$Res>  {
  factory $OpenFoodFactsProductDtoCopyWith(OpenFoodFactsProductDto value, $Res Function(OpenFoodFactsProductDto) _then) = _$OpenFoodFactsProductDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'product_name') String? productName,@JsonKey(name: 'product_name_en') String? productNameEn, String? brands, Map<String, dynamic> nutriments,@JsonKey(name: 'serving_size') String? servingSize,@JsonKey(name: 'serving_quantity', fromJson: lenientNumber) double? servingQuantity,@JsonKey(name: 'serving_quantity_unit') String? servingQuantityUnit,@JsonKey(name: 'product_quantity', fromJson: lenientNumber) double? productQuantity,@JsonKey(name: 'product_quantity_unit') String? productQuantityUnit
});




}
/// @nodoc
class _$OpenFoodFactsProductDtoCopyWithImpl<$Res>
    implements $OpenFoodFactsProductDtoCopyWith<$Res> {
  _$OpenFoodFactsProductDtoCopyWithImpl(this._self, this._then);

  final OpenFoodFactsProductDto _self;
  final $Res Function(OpenFoodFactsProductDto) _then;

/// Create a copy of OpenFoodFactsProductDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? productName = freezed,Object? productNameEn = freezed,Object? brands = freezed,Object? nutriments = null,Object? servingSize = freezed,Object? servingQuantity = freezed,Object? servingQuantityUnit = freezed,Object? productQuantity = freezed,Object? productQuantityUnit = freezed,}) {
  return _then(OpenFoodFactsProductDto(
productName: freezed == productName ? _self.productName : productName // ignore: cast_nullable_to_non_nullable
as String?,productNameEn: freezed == productNameEn ? _self.productNameEn : productNameEn // ignore: cast_nullable_to_non_nullable
as String?,brands: freezed == brands ? _self.brands : brands // ignore: cast_nullable_to_non_nullable
as String?,nutriments: null == nutriments ? _self.nutriments : nutriments // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,servingSize: freezed == servingSize ? _self.servingSize : servingSize // ignore: cast_nullable_to_non_nullable
as String?,servingQuantity: freezed == servingQuantity ? _self.servingQuantity : servingQuantity // ignore: cast_nullable_to_non_nullable
as double?,servingQuantityUnit: freezed == servingQuantityUnit ? _self.servingQuantityUnit : servingQuantityUnit // ignore: cast_nullable_to_non_nullable
as String?,productQuantity: freezed == productQuantity ? _self.productQuantity : productQuantity // ignore: cast_nullable_to_non_nullable
as double?,productQuantityUnit: freezed == productQuantityUnit ? _self.productQuantityUnit : productQuantityUnit // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [OpenFoodFactsProductDto].
extension OpenFoodFactsProductDtoPatterns on OpenFoodFactsProductDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OpenFoodFactsProductDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OpenFoodFactsProductDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OpenFoodFactsProductDto value)  $default,){
final _that = this;
switch (_that) {
case _OpenFoodFactsProductDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OpenFoodFactsProductDto value)?  $default,){
final _that = this;
switch (_that) {
case _OpenFoodFactsProductDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'product_name')  String? productName, @JsonKey(name: 'product_name_en')  String? productNameEn,  String? brands,  Map<String, dynamic> nutriments, @JsonKey(name: 'serving_size')  String? servingSize, @JsonKey(name: 'serving_quantity', fromJson: lenientNumber)  double? servingQuantity, @JsonKey(name: 'serving_quantity_unit')  String? servingQuantityUnit, @JsonKey(name: 'product_quantity', fromJson: lenientNumber)  double? productQuantity, @JsonKey(name: 'product_quantity_unit')  String? productQuantityUnit)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OpenFoodFactsProductDto() when $default != null:
return $default(_that.productName,_that.productNameEn,_that.brands,_that.nutriments,_that.servingSize,_that.servingQuantity,_that.servingQuantityUnit,_that.productQuantity,_that.productQuantityUnit);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'product_name')  String? productName, @JsonKey(name: 'product_name_en')  String? productNameEn,  String? brands,  Map<String, dynamic> nutriments, @JsonKey(name: 'serving_size')  String? servingSize, @JsonKey(name: 'serving_quantity', fromJson: lenientNumber)  double? servingQuantity, @JsonKey(name: 'serving_quantity_unit')  String? servingQuantityUnit, @JsonKey(name: 'product_quantity', fromJson: lenientNumber)  double? productQuantity, @JsonKey(name: 'product_quantity_unit')  String? productQuantityUnit)  $default,) {final _that = this;
switch (_that) {
case _OpenFoodFactsProductDto():
return $default(_that.productName,_that.productNameEn,_that.brands,_that.nutriments,_that.servingSize,_that.servingQuantity,_that.servingQuantityUnit,_that.productQuantity,_that.productQuantityUnit);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'product_name')  String? productName, @JsonKey(name: 'product_name_en')  String? productNameEn,  String? brands,  Map<String, dynamic> nutriments, @JsonKey(name: 'serving_size')  String? servingSize, @JsonKey(name: 'serving_quantity', fromJson: lenientNumber)  double? servingQuantity, @JsonKey(name: 'serving_quantity_unit')  String? servingQuantityUnit, @JsonKey(name: 'product_quantity', fromJson: lenientNumber)  double? productQuantity, @JsonKey(name: 'product_quantity_unit')  String? productQuantityUnit)?  $default,) {final _that = this;
switch (_that) {
case _OpenFoodFactsProductDto() when $default != null:
return $default(_that.productName,_that.productNameEn,_that.brands,_that.nutriments,_that.servingSize,_that.servingQuantity,_that.servingQuantityUnit,_that.productQuantity,_that.productQuantityUnit);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable(createToJson: false)

class _OpenFoodFactsProductDto extends OpenFoodFactsProductDto {
  const _OpenFoodFactsProductDto({@JsonKey(name: 'product_name') this.productName, @JsonKey(name: 'product_name_en') this.productNameEn, this.brands,  Map<String, dynamic> nutriments = const <String, dynamic>{}, @JsonKey(name: 'serving_size') this.servingSize, @JsonKey(name: 'serving_quantity', fromJson: lenientNumber) this.servingQuantity, @JsonKey(name: 'serving_quantity_unit') this.servingQuantityUnit, @JsonKey(name: 'product_quantity', fromJson: lenientNumber) this.productQuantity, @JsonKey(name: 'product_quantity_unit') this.productQuantityUnit}): _nutriments = nutriments,super._();
  factory _OpenFoodFactsProductDto.fromJson(Map<String, dynamic> json) => _$OpenFoodFactsProductDtoFromJson(json);

@override@JsonKey(name: 'product_name') final  String? productName;
@override@JsonKey(name: 'product_name_en') final  String? productNameEn;
@override final  String? brands;
 final  Map<String, dynamic> _nutriments;
@override@JsonKey() Map<String, dynamic> get nutriments {
  if (_nutriments is EqualUnmodifiableMapView) return _nutriments;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_nutriments);
}

@override@JsonKey(name: 'serving_size') final  String? servingSize;
@override@JsonKey(name: 'serving_quantity', fromJson: lenientNumber) final  double? servingQuantity;
@override@JsonKey(name: 'serving_quantity_unit') final  String? servingQuantityUnit;
@override@JsonKey(name: 'product_quantity', fromJson: lenientNumber) final  double? productQuantity;
@override@JsonKey(name: 'product_quantity_unit') final  String? productQuantityUnit;

/// Create a copy of OpenFoodFactsProductDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OpenFoodFactsProductDtoCopyWith<_OpenFoodFactsProductDto> get copyWith => __$OpenFoodFactsProductDtoCopyWithImpl<_OpenFoodFactsProductDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OpenFoodFactsProductDto&&(identical(other.productName, productName) || other.productName == productName)&&(identical(other.productNameEn, productNameEn) || other.productNameEn == productNameEn)&&(identical(other.brands, brands) || other.brands == brands)&&const DeepCollectionEquality().equals(other.nutriments, _nutriments)&&(identical(other.servingSize, servingSize) || other.servingSize == servingSize)&&(identical(other.servingQuantity, servingQuantity) || other.servingQuantity == servingQuantity)&&(identical(other.servingQuantityUnit, servingQuantityUnit) || other.servingQuantityUnit == servingQuantityUnit)&&(identical(other.productQuantity, productQuantity) || other.productQuantity == productQuantity)&&(identical(other.productQuantityUnit, productQuantityUnit) || other.productQuantityUnit == productQuantityUnit));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,productName,productNameEn,brands,const DeepCollectionEquality().hash(_nutriments),servingSize,servingQuantity,servingQuantityUnit,productQuantity,productQuantityUnit);
}

@override
String toString() {
    return 'OpenFoodFactsProductDto(productName: $productName, productNameEn: $productNameEn, brands: $brands, nutriments: $nutriments, servingSize: $servingSize, servingQuantity: $servingQuantity, servingQuantityUnit: $servingQuantityUnit, productQuantity: $productQuantity, productQuantityUnit: $productQuantityUnit)';
}


}

/// @nodoc
abstract mixin class _$OpenFoodFactsProductDtoCopyWith<$Res> implements $OpenFoodFactsProductDtoCopyWith<$Res> {
  factory _$OpenFoodFactsProductDtoCopyWith(_OpenFoodFactsProductDto value, $Res Function(_OpenFoodFactsProductDto) _then) = __$OpenFoodFactsProductDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'product_name') String? productName,@JsonKey(name: 'product_name_en') String? productNameEn, String? brands, Map<String, dynamic> nutriments,@JsonKey(name: 'serving_size') String? servingSize,@JsonKey(name: 'serving_quantity', fromJson: lenientNumber) double? servingQuantity,@JsonKey(name: 'serving_quantity_unit') String? servingQuantityUnit,@JsonKey(name: 'product_quantity', fromJson: lenientNumber) double? productQuantity,@JsonKey(name: 'product_quantity_unit') String? productQuantityUnit
});




}
/// @nodoc
class __$OpenFoodFactsProductDtoCopyWithImpl<$Res>
    implements _$OpenFoodFactsProductDtoCopyWith<$Res> {
  __$OpenFoodFactsProductDtoCopyWithImpl(this._self, this._then);

  final _OpenFoodFactsProductDto _self;
  final $Res Function(_OpenFoodFactsProductDto) _then;

/// Create a copy of OpenFoodFactsProductDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? productName = freezed,Object? productNameEn = freezed,Object? brands = freezed,Object? nutriments = null,Object? servingSize = freezed,Object? servingQuantity = freezed,Object? servingQuantityUnit = freezed,Object? productQuantity = freezed,Object? productQuantityUnit = freezed,}) {
  return _then(_OpenFoodFactsProductDto(
productName: freezed == productName ? _self.productName : productName // ignore: cast_nullable_to_non_nullable
as String?,productNameEn: freezed == productNameEn ? _self.productNameEn : productNameEn // ignore: cast_nullable_to_non_nullable
as String?,brands: freezed == brands ? _self.brands : brands // ignore: cast_nullable_to_non_nullable
as String?,nutriments: null == nutriments ? _self._nutriments : nutriments // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,servingSize: freezed == servingSize ? _self.servingSize : servingSize // ignore: cast_nullable_to_non_nullable
as String?,servingQuantity: freezed == servingQuantity ? _self.servingQuantity : servingQuantity // ignore: cast_nullable_to_non_nullable
as double?,servingQuantityUnit: freezed == servingQuantityUnit ? _self.servingQuantityUnit : servingQuantityUnit // ignore: cast_nullable_to_non_nullable
as String?,productQuantity: freezed == productQuantity ? _self.productQuantity : productQuantity // ignore: cast_nullable_to_non_nullable
as double?,productQuantityUnit: freezed == productQuantityUnit ? _self.productQuantityUnit : productQuantityUnit // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
