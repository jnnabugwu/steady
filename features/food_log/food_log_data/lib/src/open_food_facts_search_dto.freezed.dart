// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'open_food_facts_search_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$OpenFoodFactsSearchReplyDto {

/// The products found, best first.
 List<OpenFoodFactsSearchHitDto> get hits;
/// Create a copy of OpenFoodFactsSearchReplyDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OpenFoodFactsSearchReplyDtoCopyWith<OpenFoodFactsSearchReplyDto> get copyWith => _$OpenFoodFactsSearchReplyDtoCopyWithImpl<OpenFoodFactsSearchReplyDto>(this as OpenFoodFactsSearchReplyDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as OpenFoodFactsSearchReplyDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OpenFoodFactsSearchReplyDto&&const DeepCollectionEquality().equals(other.hits, _this.hits));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OpenFoodFactsSearchReplyDto;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.hits));
}

@override
String toString() {
  final _this = this as OpenFoodFactsSearchReplyDto;
  return 'OpenFoodFactsSearchReplyDto(hits: ${_this.hits})';
}


}

/// @nodoc
abstract mixin class $OpenFoodFactsSearchReplyDtoCopyWith<$Res>  {
  factory $OpenFoodFactsSearchReplyDtoCopyWith(OpenFoodFactsSearchReplyDto value, $Res Function(OpenFoodFactsSearchReplyDto) _then) = _$OpenFoodFactsSearchReplyDtoCopyWithImpl;
@useResult
$Res call({
 List<OpenFoodFactsSearchHitDto> hits
});




}
/// @nodoc
class _$OpenFoodFactsSearchReplyDtoCopyWithImpl<$Res>
    implements $OpenFoodFactsSearchReplyDtoCopyWith<$Res> {
  _$OpenFoodFactsSearchReplyDtoCopyWithImpl(this._self, this._then);

  final OpenFoodFactsSearchReplyDto _self;
  final $Res Function(OpenFoodFactsSearchReplyDto) _then;

/// Create a copy of OpenFoodFactsSearchReplyDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? hits = null,}) {
  return _then(OpenFoodFactsSearchReplyDto(
hits: null == hits ? _self.hits : hits // ignore: cast_nullable_to_non_nullable
as List<OpenFoodFactsSearchHitDto>,
  ));
}

}


/// Adds pattern-matching-related methods to [OpenFoodFactsSearchReplyDto].
extension OpenFoodFactsSearchReplyDtoPatterns on OpenFoodFactsSearchReplyDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OpenFoodFactsSearchReplyDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OpenFoodFactsSearchReplyDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OpenFoodFactsSearchReplyDto value)  $default,){
final _that = this;
switch (_that) {
case _OpenFoodFactsSearchReplyDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OpenFoodFactsSearchReplyDto value)?  $default,){
final _that = this;
switch (_that) {
case _OpenFoodFactsSearchReplyDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<OpenFoodFactsSearchHitDto> hits)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OpenFoodFactsSearchReplyDto() when $default != null:
return $default(_that.hits);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<OpenFoodFactsSearchHitDto> hits)  $default,) {final _that = this;
switch (_that) {
case _OpenFoodFactsSearchReplyDto():
return $default(_that.hits);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<OpenFoodFactsSearchHitDto> hits)?  $default,) {final _that = this;
switch (_that) {
case _OpenFoodFactsSearchReplyDto() when $default != null:
return $default(_that.hits);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable(createToJson: false)

class _OpenFoodFactsSearchReplyDto implements OpenFoodFactsSearchReplyDto {
  const _OpenFoodFactsSearchReplyDto({ List<OpenFoodFactsSearchHitDto> hits = const <OpenFoodFactsSearchHitDto>[]}): _hits = hits;
  factory _OpenFoodFactsSearchReplyDto.fromJson(Map<String, dynamic> json) => _$OpenFoodFactsSearchReplyDtoFromJson(json);

/// The products found, best first.
 final  List<OpenFoodFactsSearchHitDto> _hits;
/// The products found, best first.
@override@JsonKey() List<OpenFoodFactsSearchHitDto> get hits {
  if (_hits is EqualUnmodifiableListView) return _hits;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_hits);
}


/// Create a copy of OpenFoodFactsSearchReplyDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OpenFoodFactsSearchReplyDtoCopyWith<_OpenFoodFactsSearchReplyDto> get copyWith => __$OpenFoodFactsSearchReplyDtoCopyWithImpl<_OpenFoodFactsSearchReplyDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OpenFoodFactsSearchReplyDto&&const DeepCollectionEquality().equals(other.hits, _hits));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_hits));
}

@override
String toString() {
    return 'OpenFoodFactsSearchReplyDto(hits: $hits)';
}


}

/// @nodoc
abstract mixin class _$OpenFoodFactsSearchReplyDtoCopyWith<$Res> implements $OpenFoodFactsSearchReplyDtoCopyWith<$Res> {
  factory _$OpenFoodFactsSearchReplyDtoCopyWith(_OpenFoodFactsSearchReplyDto value, $Res Function(_OpenFoodFactsSearchReplyDto) _then) = __$OpenFoodFactsSearchReplyDtoCopyWithImpl;
@override @useResult
$Res call({
 List<OpenFoodFactsSearchHitDto> hits
});




}
/// @nodoc
class __$OpenFoodFactsSearchReplyDtoCopyWithImpl<$Res>
    implements _$OpenFoodFactsSearchReplyDtoCopyWith<$Res> {
  __$OpenFoodFactsSearchReplyDtoCopyWithImpl(this._self, this._then);

  final _OpenFoodFactsSearchReplyDto _self;
  final $Res Function(_OpenFoodFactsSearchReplyDto) _then;

/// Create a copy of OpenFoodFactsSearchReplyDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? hits = null,}) {
  return _then(_OpenFoodFactsSearchReplyDto(
hits: null == hits ? _self._hits : hits // ignore: cast_nullable_to_non_nullable
as List<OpenFoodFactsSearchHitDto>,
  ));
}


}


/// @nodoc
mixin _$OpenFoodFactsSearchHitDto {

@JsonKey(fromJson: _readText) String? get code;@JsonKey(name: 'product_name', fromJson: _readText) String? get productName;@JsonKey(fromJson: _readBrands) List<String> get brands;@JsonKey(name: 'serving_size', fromJson: _readText) String? get servingSize; Map<String, dynamic> get nutriments;
/// Create a copy of OpenFoodFactsSearchHitDto
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OpenFoodFactsSearchHitDtoCopyWith<OpenFoodFactsSearchHitDto> get copyWith => _$OpenFoodFactsSearchHitDtoCopyWithImpl<OpenFoodFactsSearchHitDto>(this as OpenFoodFactsSearchHitDto, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as OpenFoodFactsSearchHitDto;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OpenFoodFactsSearchHitDto&&(identical(other.code, _this.code) || other.code == _this.code)&&(identical(other.productName, _this.productName) || other.productName == _this.productName)&&const DeepCollectionEquality().equals(other.brands, _this.brands)&&(identical(other.servingSize, _this.servingSize) || other.servingSize == _this.servingSize)&&const DeepCollectionEquality().equals(other.nutriments, _this.nutriments));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OpenFoodFactsSearchHitDto;
  return Object.hash(runtimeType,_this.code,_this.productName,const DeepCollectionEquality().hash(_this.brands),_this.servingSize,const DeepCollectionEquality().hash(_this.nutriments));
}

@override
String toString() {
  final _this = this as OpenFoodFactsSearchHitDto;
  return 'OpenFoodFactsSearchHitDto(code: ${_this.code}, productName: ${_this.productName}, brands: ${_this.brands}, servingSize: ${_this.servingSize}, nutriments: ${_this.nutriments})';
}


}

/// @nodoc
abstract mixin class $OpenFoodFactsSearchHitDtoCopyWith<$Res>  {
  factory $OpenFoodFactsSearchHitDtoCopyWith(OpenFoodFactsSearchHitDto value, $Res Function(OpenFoodFactsSearchHitDto) _then) = _$OpenFoodFactsSearchHitDtoCopyWithImpl;
@useResult
$Res call({
@JsonKey(fromJson: _readText) String? code,@JsonKey(name: 'product_name', fromJson: _readText) String? productName,@JsonKey(fromJson: _readBrands) List<String> brands,@JsonKey(name: 'serving_size', fromJson: _readText) String? servingSize, Map<String, dynamic> nutriments
});




}
/// @nodoc
class _$OpenFoodFactsSearchHitDtoCopyWithImpl<$Res>
    implements $OpenFoodFactsSearchHitDtoCopyWith<$Res> {
  _$OpenFoodFactsSearchHitDtoCopyWithImpl(this._self, this._then);

  final OpenFoodFactsSearchHitDto _self;
  final $Res Function(OpenFoodFactsSearchHitDto) _then;

/// Create a copy of OpenFoodFactsSearchHitDto
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = freezed,Object? productName = freezed,Object? brands = null,Object? servingSize = freezed,Object? nutriments = null,}) {
  return _then(OpenFoodFactsSearchHitDto(
code: freezed == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String?,productName: freezed == productName ? _self.productName : productName // ignore: cast_nullable_to_non_nullable
as String?,brands: null == brands ? _self.brands : brands // ignore: cast_nullable_to_non_nullable
as List<String>,servingSize: freezed == servingSize ? _self.servingSize : servingSize // ignore: cast_nullable_to_non_nullable
as String?,nutriments: null == nutriments ? _self.nutriments : nutriments // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,
  ));
}

}


/// Adds pattern-matching-related methods to [OpenFoodFactsSearchHitDto].
extension OpenFoodFactsSearchHitDtoPatterns on OpenFoodFactsSearchHitDto {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OpenFoodFactsSearchHitDto value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OpenFoodFactsSearchHitDto() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OpenFoodFactsSearchHitDto value)  $default,){
final _that = this;
switch (_that) {
case _OpenFoodFactsSearchHitDto():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OpenFoodFactsSearchHitDto value)?  $default,){
final _that = this;
switch (_that) {
case _OpenFoodFactsSearchHitDto() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(fromJson: _readText)  String? code, @JsonKey(name: 'product_name', fromJson: _readText)  String? productName, @JsonKey(fromJson: _readBrands)  List<String> brands, @JsonKey(name: 'serving_size', fromJson: _readText)  String? servingSize,  Map<String, dynamic> nutriments)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OpenFoodFactsSearchHitDto() when $default != null:
return $default(_that.code,_that.productName,_that.brands,_that.servingSize,_that.nutriments);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(fromJson: _readText)  String? code, @JsonKey(name: 'product_name', fromJson: _readText)  String? productName, @JsonKey(fromJson: _readBrands)  List<String> brands, @JsonKey(name: 'serving_size', fromJson: _readText)  String? servingSize,  Map<String, dynamic> nutriments)  $default,) {final _that = this;
switch (_that) {
case _OpenFoodFactsSearchHitDto():
return $default(_that.code,_that.productName,_that.brands,_that.servingSize,_that.nutriments);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(fromJson: _readText)  String? code, @JsonKey(name: 'product_name', fromJson: _readText)  String? productName, @JsonKey(fromJson: _readBrands)  List<String> brands, @JsonKey(name: 'serving_size', fromJson: _readText)  String? servingSize,  Map<String, dynamic> nutriments)?  $default,) {final _that = this;
switch (_that) {
case _OpenFoodFactsSearchHitDto() when $default != null:
return $default(_that.code,_that.productName,_that.brands,_that.servingSize,_that.nutriments);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable(createToJson: false)

class _OpenFoodFactsSearchHitDto extends OpenFoodFactsSearchHitDto {
  const _OpenFoodFactsSearchHitDto({@JsonKey(fromJson: _readText) this.code, @JsonKey(name: 'product_name', fromJson: _readText) this.productName, @JsonKey(fromJson: _readBrands)  List<String> brands = const <String>[], @JsonKey(name: 'serving_size', fromJson: _readText) this.servingSize,  Map<String, dynamic> nutriments = const <String, dynamic>{}}): _brands = brands,_nutriments = nutriments,super._();
  factory _OpenFoodFactsSearchHitDto.fromJson(Map<String, dynamic> json) => _$OpenFoodFactsSearchHitDtoFromJson(json);

@override@JsonKey(fromJson: _readText) final  String? code;
@override@JsonKey(name: 'product_name', fromJson: _readText) final  String? productName;
 final  List<String> _brands;
@override@JsonKey(fromJson: _readBrands) List<String> get brands {
  if (_brands is EqualUnmodifiableListView) return _brands;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_brands);
}

@override@JsonKey(name: 'serving_size', fromJson: _readText) final  String? servingSize;
 final  Map<String, dynamic> _nutriments;
@override@JsonKey() Map<String, dynamic> get nutriments {
  if (_nutriments is EqualUnmodifiableMapView) return _nutriments;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_nutriments);
}


/// Create a copy of OpenFoodFactsSearchHitDto
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OpenFoodFactsSearchHitDtoCopyWith<_OpenFoodFactsSearchHitDto> get copyWith => __$OpenFoodFactsSearchHitDtoCopyWithImpl<_OpenFoodFactsSearchHitDto>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OpenFoodFactsSearchHitDto&&(identical(other.code, code) || other.code == code)&&(identical(other.productName, productName) || other.productName == productName)&&const DeepCollectionEquality().equals(other.brands, _brands)&&(identical(other.servingSize, servingSize) || other.servingSize == servingSize)&&const DeepCollectionEquality().equals(other.nutriments, _nutriments));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,code,productName,const DeepCollectionEquality().hash(_brands),servingSize,const DeepCollectionEquality().hash(_nutriments));
}

@override
String toString() {
    return 'OpenFoodFactsSearchHitDto(code: $code, productName: $productName, brands: $brands, servingSize: $servingSize, nutriments: $nutriments)';
}


}

/// @nodoc
abstract mixin class _$OpenFoodFactsSearchHitDtoCopyWith<$Res> implements $OpenFoodFactsSearchHitDtoCopyWith<$Res> {
  factory _$OpenFoodFactsSearchHitDtoCopyWith(_OpenFoodFactsSearchHitDto value, $Res Function(_OpenFoodFactsSearchHitDto) _then) = __$OpenFoodFactsSearchHitDtoCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(fromJson: _readText) String? code,@JsonKey(name: 'product_name', fromJson: _readText) String? productName,@JsonKey(fromJson: _readBrands) List<String> brands,@JsonKey(name: 'serving_size', fromJson: _readText) String? servingSize, Map<String, dynamic> nutriments
});




}
/// @nodoc
class __$OpenFoodFactsSearchHitDtoCopyWithImpl<$Res>
    implements _$OpenFoodFactsSearchHitDtoCopyWith<$Res> {
  __$OpenFoodFactsSearchHitDtoCopyWithImpl(this._self, this._then);

  final _OpenFoodFactsSearchHitDto _self;
  final $Res Function(_OpenFoodFactsSearchHitDto) _then;

/// Create a copy of OpenFoodFactsSearchHitDto
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = freezed,Object? productName = freezed,Object? brands = null,Object? servingSize = freezed,Object? nutriments = null,}) {
  return _then(_OpenFoodFactsSearchHitDto(
code: freezed == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String?,productName: freezed == productName ? _self.productName : productName // ignore: cast_nullable_to_non_nullable
as String?,brands: null == brands ? _self._brands : brands // ignore: cast_nullable_to_non_nullable
as List<String>,servingSize: freezed == servingSize ? _self.servingSize : servingSize // ignore: cast_nullable_to_non_nullable
as String?,nutriments: null == nutriments ? _self._nutriments : nutriments // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,
  ));
}


}

// dart format on
