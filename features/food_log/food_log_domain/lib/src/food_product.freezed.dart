// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'food_product.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ProductNutrients {

/// Calories, or `null`.
 double? get kcal;/// Protein in grams, or `null`.
 double? get proteinGrams;/// Total carbohydrate in grams, or `null`.
 double? get carbsGrams;/// Total fat in grams, or `null`.
 double? get fatGrams;
/// Create a copy of ProductNutrients
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProductNutrientsCopyWith<ProductNutrients> get copyWith => _$ProductNutrientsCopyWithImpl<ProductNutrients>(this as ProductNutrients, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ProductNutrients;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProductNutrients&&(identical(other.kcal, _this.kcal) || other.kcal == _this.kcal)&&(identical(other.proteinGrams, _this.proteinGrams) || other.proteinGrams == _this.proteinGrams)&&(identical(other.carbsGrams, _this.carbsGrams) || other.carbsGrams == _this.carbsGrams)&&(identical(other.fatGrams, _this.fatGrams) || other.fatGrams == _this.fatGrams));
}


@override
int get hashCode {
  final _this = this as ProductNutrients;
  return Object.hash(runtimeType,_this.kcal,_this.proteinGrams,_this.carbsGrams,_this.fatGrams);
}

@override
String toString() {
  final _this = this as ProductNutrients;
  return 'ProductNutrients(kcal: ${_this.kcal}, proteinGrams: ${_this.proteinGrams}, carbsGrams: ${_this.carbsGrams}, fatGrams: ${_this.fatGrams})';
}


}

/// @nodoc
abstract mixin class $ProductNutrientsCopyWith<$Res>  {
  factory $ProductNutrientsCopyWith(ProductNutrients value, $Res Function(ProductNutrients) _then) = _$ProductNutrientsCopyWithImpl;
@useResult
$Res call({
 double? kcal, double? proteinGrams, double? carbsGrams, double? fatGrams
});




}
/// @nodoc
class _$ProductNutrientsCopyWithImpl<$Res>
    implements $ProductNutrientsCopyWith<$Res> {
  _$ProductNutrientsCopyWithImpl(this._self, this._then);

  final ProductNutrients _self;
  final $Res Function(ProductNutrients) _then;

/// Create a copy of ProductNutrients
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kcal = freezed,Object? proteinGrams = freezed,Object? carbsGrams = freezed,Object? fatGrams = freezed,}) {
  return _then(ProductNutrients(
kcal: freezed == kcal ? _self.kcal : kcal // ignore: cast_nullable_to_non_nullable
as double?,proteinGrams: freezed == proteinGrams ? _self.proteinGrams : proteinGrams // ignore: cast_nullable_to_non_nullable
as double?,carbsGrams: freezed == carbsGrams ? _self.carbsGrams : carbsGrams // ignore: cast_nullable_to_non_nullable
as double?,fatGrams: freezed == fatGrams ? _self.fatGrams : fatGrams // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}

}


/// Adds pattern-matching-related methods to [ProductNutrients].
extension ProductNutrientsPatterns on ProductNutrients {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProductNutrients value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProductNutrients() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProductNutrients value)  $default,){
final _that = this;
switch (_that) {
case _ProductNutrients():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProductNutrients value)?  $default,){
final _that = this;
switch (_that) {
case _ProductNutrients() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( double? kcal,  double? proteinGrams,  double? carbsGrams,  double? fatGrams)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProductNutrients() when $default != null:
return $default(_that.kcal,_that.proteinGrams,_that.carbsGrams,_that.fatGrams);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( double? kcal,  double? proteinGrams,  double? carbsGrams,  double? fatGrams)  $default,) {final _that = this;
switch (_that) {
case _ProductNutrients():
return $default(_that.kcal,_that.proteinGrams,_that.carbsGrams,_that.fatGrams);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( double? kcal,  double? proteinGrams,  double? carbsGrams,  double? fatGrams)?  $default,) {final _that = this;
switch (_that) {
case _ProductNutrients() when $default != null:
return $default(_that.kcal,_that.proteinGrams,_that.carbsGrams,_that.fatGrams);case _:
  return null;

}
}

}

/// @nodoc


class _ProductNutrients extends ProductNutrients {
  const _ProductNutrients({this.kcal, this.proteinGrams, this.carbsGrams, this.fatGrams}): super._();
  

/// Calories, or `null`.
@override final  double? kcal;
/// Protein in grams, or `null`.
@override final  double? proteinGrams;
/// Total carbohydrate in grams, or `null`.
@override final  double? carbsGrams;
/// Total fat in grams, or `null`.
@override final  double? fatGrams;

/// Create a copy of ProductNutrients
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProductNutrientsCopyWith<_ProductNutrients> get copyWith => __$ProductNutrientsCopyWithImpl<_ProductNutrients>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProductNutrients&&(identical(other.kcal, kcal) || other.kcal == kcal)&&(identical(other.proteinGrams, proteinGrams) || other.proteinGrams == proteinGrams)&&(identical(other.carbsGrams, carbsGrams) || other.carbsGrams == carbsGrams)&&(identical(other.fatGrams, fatGrams) || other.fatGrams == fatGrams));
}


@override
int get hashCode {
    return Object.hash(runtimeType,kcal,proteinGrams,carbsGrams,fatGrams);
}

@override
String toString() {
    return 'ProductNutrients(kcal: $kcal, proteinGrams: $proteinGrams, carbsGrams: $carbsGrams, fatGrams: $fatGrams)';
}


}

/// @nodoc
abstract mixin class _$ProductNutrientsCopyWith<$Res> implements $ProductNutrientsCopyWith<$Res> {
  factory _$ProductNutrientsCopyWith(_ProductNutrients value, $Res Function(_ProductNutrients) _then) = __$ProductNutrientsCopyWithImpl;
@override @useResult
$Res call({
 double? kcal, double? proteinGrams, double? carbsGrams, double? fatGrams
});




}
/// @nodoc
class __$ProductNutrientsCopyWithImpl<$Res>
    implements _$ProductNutrientsCopyWith<$Res> {
  __$ProductNutrientsCopyWithImpl(this._self, this._then);

  final _ProductNutrients _self;
  final $Res Function(_ProductNutrients) _then;

/// Create a copy of ProductNutrients
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kcal = freezed,Object? proteinGrams = freezed,Object? carbsGrams = freezed,Object? fatGrams = freezed,}) {
  return _then(_ProductNutrients(
kcal: freezed == kcal ? _self.kcal : kcal // ignore: cast_nullable_to_non_nullable
as double?,proteinGrams: freezed == proteinGrams ? _self.proteinGrams : proteinGrams // ignore: cast_nullable_to_non_nullable
as double?,carbsGrams: freezed == carbsGrams ? _self.carbsGrams : carbsGrams // ignore: cast_nullable_to_non_nullable
as double?,fatGrams: freezed == fatGrams ? _self.fatGrams : fatGrams // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}


}

/// @nodoc
mixin _$FoodProduct {

/// The barcode, as looked up (13 digits for EAN-13 and UPC-A).
 String get code;/// Its name ("Hazelnut Spread With Cocoa"), or `null`.
 String? get name;/// Its brand ("Nutella"), or `null`.
 String? get brand;/// The values for one serving, as recorded, or `null`.
 ProductNutrients? get perServing;/// The values for 100 g (100 mL where [liquid]), or `null`.
 ProductNutrients? get per100;/// The serving size as recorded ("2 tbsp (37 g)"), or `null`.
 String? get servingSize;/// One serving's weight in grams (mL where [liquid]), or `null`.
 double? get servingQuantity;/// The package's weight in grams (mL where [liquid]), or `null`.
 double? get packageQuantity;/// Whether amounts are in millilitres rather than grams.
 bool get liquid;
/// Create a copy of FoodProduct
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FoodProductCopyWith<FoodProduct> get copyWith => _$FoodProductCopyWithImpl<FoodProduct>(this as FoodProduct, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as FoodProduct;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FoodProduct&&(identical(other.code, _this.code) || other.code == _this.code)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.brand, _this.brand) || other.brand == _this.brand)&&(identical(other.perServing, _this.perServing) || other.perServing == _this.perServing)&&(identical(other.per100, _this.per100) || other.per100 == _this.per100)&&(identical(other.servingSize, _this.servingSize) || other.servingSize == _this.servingSize)&&(identical(other.servingQuantity, _this.servingQuantity) || other.servingQuantity == _this.servingQuantity)&&(identical(other.packageQuantity, _this.packageQuantity) || other.packageQuantity == _this.packageQuantity)&&(identical(other.liquid, _this.liquid) || other.liquid == _this.liquid));
}


@override
int get hashCode {
  final _this = this as FoodProduct;
  return Object.hash(runtimeType,_this.code,_this.name,_this.brand,_this.perServing,_this.per100,_this.servingSize,_this.servingQuantity,_this.packageQuantity,_this.liquid);
}

@override
String toString() {
  final _this = this as FoodProduct;
  return 'FoodProduct(code: ${_this.code}, name: ${_this.name}, brand: ${_this.brand}, perServing: ${_this.perServing}, per100: ${_this.per100}, servingSize: ${_this.servingSize}, servingQuantity: ${_this.servingQuantity}, packageQuantity: ${_this.packageQuantity}, liquid: ${_this.liquid})';
}


}

/// @nodoc
abstract mixin class $FoodProductCopyWith<$Res>  {
  factory $FoodProductCopyWith(FoodProduct value, $Res Function(FoodProduct) _then) = _$FoodProductCopyWithImpl;
@useResult
$Res call({
 String code, String? name, String? brand, ProductNutrients? perServing, ProductNutrients? per100, String? servingSize, double? servingQuantity, double? packageQuantity, bool liquid
});


$ProductNutrientsCopyWith<$Res>? get perServing;$ProductNutrientsCopyWith<$Res>? get per100;

}
/// @nodoc
class _$FoodProductCopyWithImpl<$Res>
    implements $FoodProductCopyWith<$Res> {
  _$FoodProductCopyWithImpl(this._self, this._then);

  final FoodProduct _self;
  final $Res Function(FoodProduct) _then;

/// Create a copy of FoodProduct
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? name = freezed,Object? brand = freezed,Object? perServing = freezed,Object? per100 = freezed,Object? servingSize = freezed,Object? servingQuantity = freezed,Object? packageQuantity = freezed,Object? liquid = null,}) {
  return _then(FoodProduct(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,brand: freezed == brand ? _self.brand : brand // ignore: cast_nullable_to_non_nullable
as String?,perServing: freezed == perServing ? _self.perServing : perServing // ignore: cast_nullable_to_non_nullable
as ProductNutrients?,per100: freezed == per100 ? _self.per100 : per100 // ignore: cast_nullable_to_non_nullable
as ProductNutrients?,servingSize: freezed == servingSize ? _self.servingSize : servingSize // ignore: cast_nullable_to_non_nullable
as String?,servingQuantity: freezed == servingQuantity ? _self.servingQuantity : servingQuantity // ignore: cast_nullable_to_non_nullable
as double?,packageQuantity: freezed == packageQuantity ? _self.packageQuantity : packageQuantity // ignore: cast_nullable_to_non_nullable
as double?,liquid: null == liquid ? _self.liquid : liquid // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of FoodProduct
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ProductNutrientsCopyWith<$Res>? get perServing {
    if (_self.perServing == null) {
    return null;
  }

  return $ProductNutrientsCopyWith<$Res>(_self.perServing!, (value) {
    return _then(_self.copyWith(perServing: value));
  });
}/// Create a copy of FoodProduct
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ProductNutrientsCopyWith<$Res>? get per100 {
    if (_self.per100 == null) {
    return null;
  }

  return $ProductNutrientsCopyWith<$Res>(_self.per100!, (value) {
    return _then(_self.copyWith(per100: value));
  });
}
}


/// Adds pattern-matching-related methods to [FoodProduct].
extension FoodProductPatterns on FoodProduct {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FoodProduct value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FoodProduct() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FoodProduct value)  $default,){
final _that = this;
switch (_that) {
case _FoodProduct():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FoodProduct value)?  $default,){
final _that = this;
switch (_that) {
case _FoodProduct() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String code,  String? name,  String? brand,  ProductNutrients? perServing,  ProductNutrients? per100,  String? servingSize,  double? servingQuantity,  double? packageQuantity,  bool liquid)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FoodProduct() when $default != null:
return $default(_that.code,_that.name,_that.brand,_that.perServing,_that.per100,_that.servingSize,_that.servingQuantity,_that.packageQuantity,_that.liquid);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String code,  String? name,  String? brand,  ProductNutrients? perServing,  ProductNutrients? per100,  String? servingSize,  double? servingQuantity,  double? packageQuantity,  bool liquid)  $default,) {final _that = this;
switch (_that) {
case _FoodProduct():
return $default(_that.code,_that.name,_that.brand,_that.perServing,_that.per100,_that.servingSize,_that.servingQuantity,_that.packageQuantity,_that.liquid);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String code,  String? name,  String? brand,  ProductNutrients? perServing,  ProductNutrients? per100,  String? servingSize,  double? servingQuantity,  double? packageQuantity,  bool liquid)?  $default,) {final _that = this;
switch (_that) {
case _FoodProduct() when $default != null:
return $default(_that.code,_that.name,_that.brand,_that.perServing,_that.per100,_that.servingSize,_that.servingQuantity,_that.packageQuantity,_that.liquid);case _:
  return null;

}
}

}

/// @nodoc


class _FoodProduct extends FoodProduct {
  const _FoodProduct({required this.code, this.name, this.brand, this.perServing, this.per100, this.servingSize, this.servingQuantity, this.packageQuantity, this.liquid = false}): super._();
  

/// The barcode, as looked up (13 digits for EAN-13 and UPC-A).
@override final  String code;
/// Its name ("Hazelnut Spread With Cocoa"), or `null`.
@override final  String? name;
/// Its brand ("Nutella"), or `null`.
@override final  String? brand;
/// The values for one serving, as recorded, or `null`.
@override final  ProductNutrients? perServing;
/// The values for 100 g (100 mL where [liquid]), or `null`.
@override final  ProductNutrients? per100;
/// The serving size as recorded ("2 tbsp (37 g)"), or `null`.
@override final  String? servingSize;
/// One serving's weight in grams (mL where [liquid]), or `null`.
@override final  double? servingQuantity;
/// The package's weight in grams (mL where [liquid]), or `null`.
@override final  double? packageQuantity;
/// Whether amounts are in millilitres rather than grams.
@override@JsonKey() final  bool liquid;

/// Create a copy of FoodProduct
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FoodProductCopyWith<_FoodProduct> get copyWith => __$FoodProductCopyWithImpl<_FoodProduct>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FoodProduct&&(identical(other.code, code) || other.code == code)&&(identical(other.name, name) || other.name == name)&&(identical(other.brand, brand) || other.brand == brand)&&(identical(other.perServing, perServing) || other.perServing == perServing)&&(identical(other.per100, per100) || other.per100 == per100)&&(identical(other.servingSize, servingSize) || other.servingSize == servingSize)&&(identical(other.servingQuantity, servingQuantity) || other.servingQuantity == servingQuantity)&&(identical(other.packageQuantity, packageQuantity) || other.packageQuantity == packageQuantity)&&(identical(other.liquid, liquid) || other.liquid == liquid));
}


@override
int get hashCode {
    return Object.hash(runtimeType,code,name,brand,perServing,per100,servingSize,servingQuantity,packageQuantity,liquid);
}

@override
String toString() {
    return 'FoodProduct(code: $code, name: $name, brand: $brand, perServing: $perServing, per100: $per100, servingSize: $servingSize, servingQuantity: $servingQuantity, packageQuantity: $packageQuantity, liquid: $liquid)';
}


}

/// @nodoc
abstract mixin class _$FoodProductCopyWith<$Res> implements $FoodProductCopyWith<$Res> {
  factory _$FoodProductCopyWith(_FoodProduct value, $Res Function(_FoodProduct) _then) = __$FoodProductCopyWithImpl;
@override @useResult
$Res call({
 String code, String? name, String? brand, ProductNutrients? perServing, ProductNutrients? per100, String? servingSize, double? servingQuantity, double? packageQuantity, bool liquid
});


@override $ProductNutrientsCopyWith<$Res>? get perServing;@override $ProductNutrientsCopyWith<$Res>? get per100;

}
/// @nodoc
class __$FoodProductCopyWithImpl<$Res>
    implements _$FoodProductCopyWith<$Res> {
  __$FoodProductCopyWithImpl(this._self, this._then);

  final _FoodProduct _self;
  final $Res Function(_FoodProduct) _then;

/// Create a copy of FoodProduct
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,Object? name = freezed,Object? brand = freezed,Object? perServing = freezed,Object? per100 = freezed,Object? servingSize = freezed,Object? servingQuantity = freezed,Object? packageQuantity = freezed,Object? liquid = null,}) {
  return _then(_FoodProduct(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,brand: freezed == brand ? _self.brand : brand // ignore: cast_nullable_to_non_nullable
as String?,perServing: freezed == perServing ? _self.perServing : perServing // ignore: cast_nullable_to_non_nullable
as ProductNutrients?,per100: freezed == per100 ? _self.per100 : per100 // ignore: cast_nullable_to_non_nullable
as ProductNutrients?,servingSize: freezed == servingSize ? _self.servingSize : servingSize // ignore: cast_nullable_to_non_nullable
as String?,servingQuantity: freezed == servingQuantity ? _self.servingQuantity : servingQuantity // ignore: cast_nullable_to_non_nullable
as double?,packageQuantity: freezed == packageQuantity ? _self.packageQuantity : packageQuantity // ignore: cast_nullable_to_non_nullable
as double?,liquid: null == liquid ? _self.liquid : liquid // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of FoodProduct
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ProductNutrientsCopyWith<$Res>? get perServing {
    if (_self.perServing == null) {
    return null;
  }

  return $ProductNutrientsCopyWith<$Res>(_self.perServing!, (value) {
    return _then(_self.copyWith(perServing: value));
  });
}/// Create a copy of FoodProduct
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ProductNutrientsCopyWith<$Res>? get per100 {
    if (_self.per100 == null) {
    return null;
  }

  return $ProductNutrientsCopyWith<$Res>(_self.per100!, (value) {
    return _then(_self.copyWith(per100: value));
  });
}
}

/// @nodoc
mixin _$FoodAmount {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FoodAmount);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'FoodAmount()';
}


}

/// @nodoc
class $FoodAmountCopyWith<$Res>  {
$FoodAmountCopyWith(FoodAmount _, $Res Function(FoodAmount) __);
}


/// Adds pattern-matching-related methods to [FoodAmount].
extension FoodAmountPatterns on FoodAmount {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( FoodAmountServings value)?  servings,TResult Function( FoodAmountWeight value)?  weight,TResult Function( FoodAmountPackage value)?  package,required TResult orElse(),}){
final _that = this;
switch (_that) {
case FoodAmountServings() when servings != null:
return servings(_that);case FoodAmountWeight() when weight != null:
return weight(_that);case FoodAmountPackage() when package != null:
return package(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( FoodAmountServings value)  servings,required TResult Function( FoodAmountWeight value)  weight,required TResult Function( FoodAmountPackage value)  package,}){
final _that = this;
switch (_that) {
case FoodAmountServings():
return servings(_that);case FoodAmountWeight():
return weight(_that);case FoodAmountPackage():
return package(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( FoodAmountServings value)?  servings,TResult? Function( FoodAmountWeight value)?  weight,TResult? Function( FoodAmountPackage value)?  package,}){
final _that = this;
switch (_that) {
case FoodAmountServings() when servings != null:
return servings(_that);case FoodAmountWeight() when weight != null:
return weight(_that);case FoodAmountPackage() when package != null:
return package(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( double servings)?  servings,TResult Function( double quantity)?  weight,TResult Function()?  package,required TResult orElse(),}) {final _that = this;
switch (_that) {
case FoodAmountServings() when servings != null:
return servings(_that.servings);case FoodAmountWeight() when weight != null:
return weight(_that.quantity);case FoodAmountPackage() when package != null:
return package();case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( double servings)  servings,required TResult Function( double quantity)  weight,required TResult Function()  package,}) {final _that = this;
switch (_that) {
case FoodAmountServings():
return servings(_that.servings);case FoodAmountWeight():
return weight(_that.quantity);case FoodAmountPackage():
return package();}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( double servings)?  servings,TResult? Function( double quantity)?  weight,TResult? Function()?  package,}) {final _that = this;
switch (_that) {
case FoodAmountServings() when servings != null:
return servings(_that.servings);case FoodAmountWeight() when weight != null:
return weight(_that.quantity);case FoodAmountPackage() when package != null:
return package();case _:
  return null;

}
}

}

/// @nodoc


class FoodAmountServings implements FoodAmount {
  const FoodAmountServings(this.servings);
  

 final  double servings;

/// Create a copy of FoodAmount
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FoodAmountServingsCopyWith<FoodAmountServings> get copyWith => _$FoodAmountServingsCopyWithImpl<FoodAmountServings>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FoodAmountServings&&(identical(other.servings, servings) || other.servings == servings));
}


@override
int get hashCode {
    return Object.hash(runtimeType,servings);
}

@override
String toString() {
    return 'FoodAmount.servings(servings: $servings)';
}


}

/// @nodoc
abstract mixin class $FoodAmountServingsCopyWith<$Res> implements $FoodAmountCopyWith<$Res> {
  factory $FoodAmountServingsCopyWith(FoodAmountServings value, $Res Function(FoodAmountServings) _then) = _$FoodAmountServingsCopyWithImpl;
@useResult
$Res call({
 double servings
});




}
/// @nodoc
class _$FoodAmountServingsCopyWithImpl<$Res>
    implements $FoodAmountServingsCopyWith<$Res> {
  _$FoodAmountServingsCopyWithImpl(this._self, this._then);

  final FoodAmountServings _self;
  final $Res Function(FoodAmountServings) _then;

/// Create a copy of FoodAmount
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? servings = null,}) {
  return _then(FoodAmountServings(
null == servings ? _self.servings : servings // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

/// @nodoc


class FoodAmountWeight implements FoodAmount {
  const FoodAmountWeight(this.quantity);
  

 final  double quantity;

/// Create a copy of FoodAmount
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FoodAmountWeightCopyWith<FoodAmountWeight> get copyWith => _$FoodAmountWeightCopyWithImpl<FoodAmountWeight>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FoodAmountWeight&&(identical(other.quantity, quantity) || other.quantity == quantity));
}


@override
int get hashCode {
    return Object.hash(runtimeType,quantity);
}

@override
String toString() {
    return 'FoodAmount.weight(quantity: $quantity)';
}


}

/// @nodoc
abstract mixin class $FoodAmountWeightCopyWith<$Res> implements $FoodAmountCopyWith<$Res> {
  factory $FoodAmountWeightCopyWith(FoodAmountWeight value, $Res Function(FoodAmountWeight) _then) = _$FoodAmountWeightCopyWithImpl;
@useResult
$Res call({
 double quantity
});




}
/// @nodoc
class _$FoodAmountWeightCopyWithImpl<$Res>
    implements $FoodAmountWeightCopyWith<$Res> {
  _$FoodAmountWeightCopyWithImpl(this._self, this._then);

  final FoodAmountWeight _self;
  final $Res Function(FoodAmountWeight) _then;

/// Create a copy of FoodAmount
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? quantity = null,}) {
  return _then(FoodAmountWeight(
null == quantity ? _self.quantity : quantity // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

/// @nodoc


class FoodAmountPackage implements FoodAmount {
  const FoodAmountPackage();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is FoodAmountPackage);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'FoodAmount.package()';
}


}




// dart format on
