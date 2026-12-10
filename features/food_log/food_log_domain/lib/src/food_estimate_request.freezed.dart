// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'food_estimate_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$FoodEstimateRequest {

/// The meal's [PendingEstimate.id], a UUID ([isFoodEstimateRequestId]):
/// the same on every retry.
 String get requestId;/// What the person typed or said.
 String? get text;/// The phone's locale, as a BCP 47 tag (`en-US`; Dart's `en_US` works
/// too), so amounts come back in the units people there use.
 String get locale;
/// Create a copy of FoodEstimateRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FoodEstimateRequestCopyWith<FoodEstimateRequest> get copyWith => _$FoodEstimateRequestCopyWithImpl<FoodEstimateRequest>(this as FoodEstimateRequest, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as FoodEstimateRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FoodEstimateRequest&&(identical(other.requestId, _this.requestId) || other.requestId == _this.requestId)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.locale, _this.locale) || other.locale == _this.locale));
}


@override
int get hashCode {
  final _this = this as FoodEstimateRequest;
  return Object.hash(runtimeType,_this.requestId,_this.text,_this.locale);
}

@override
String toString() {
  final _this = this as FoodEstimateRequest;
  return 'FoodEstimateRequest(requestId: ${_this.requestId}, text: ${_this.text}, locale: ${_this.locale})';
}


}

/// @nodoc
abstract mixin class $FoodEstimateRequestCopyWith<$Res>  {
  factory $FoodEstimateRequestCopyWith(FoodEstimateRequest value, $Res Function(FoodEstimateRequest) _then) = _$FoodEstimateRequestCopyWithImpl;
@useResult
$Res call({
 String requestId, String text, String locale
});




}
/// @nodoc
class _$FoodEstimateRequestCopyWithImpl<$Res>
    implements $FoodEstimateRequestCopyWith<$Res> {
  _$FoodEstimateRequestCopyWithImpl(this._self, this._then);

  final FoodEstimateRequest _self;
  final $Res Function(FoodEstimateRequest) _then;

/// Create a copy of FoodEstimateRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? requestId = null,Object? text = null,Object? locale = null,}) {
  return _then(_self.copyWith(
requestId: null == requestId ? _self.requestId : requestId // ignore: cast_nullable_to_non_nullable
as String,text: null == text ? _self.text! : text // ignore: cast_nullable_to_non_nullable
as String,locale: null == locale ? _self.locale : locale // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [FoodEstimateRequest].
extension FoodEstimateRequestPatterns on FoodEstimateRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( DescribedFoodEstimateRequest value)?  described,TResult Function( PhotoFoodEstimateRequest value)?  photo,required TResult orElse(),}){
final _that = this;
switch (_that) {
case DescribedFoodEstimateRequest() when described != null:
return described(_that);case PhotoFoodEstimateRequest() when photo != null:
return photo(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( DescribedFoodEstimateRequest value)  described,required TResult Function( PhotoFoodEstimateRequest value)  photo,}){
final _that = this;
switch (_that) {
case DescribedFoodEstimateRequest():
return described(_that);case PhotoFoodEstimateRequest():
return photo(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( DescribedFoodEstimateRequest value)?  described,TResult? Function( PhotoFoodEstimateRequest value)?  photo,}){
final _that = this;
switch (_that) {
case DescribedFoodEstimateRequest() when described != null:
return described(_that);case PhotoFoodEstimateRequest() when photo != null:
return photo(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( String requestId,  String text,  String locale)?  described,TResult Function( String requestId,  Uint8List jpeg,  String locale,  String? text)?  photo,required TResult orElse(),}) {final _that = this;
switch (_that) {
case DescribedFoodEstimateRequest() when described != null:
return described(_that.requestId,_that.text,_that.locale);case PhotoFoodEstimateRequest() when photo != null:
return photo(_that.requestId,_that.jpeg,_that.locale,_that.text);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( String requestId,  String text,  String locale)  described,required TResult Function( String requestId,  Uint8List jpeg,  String locale,  String? text)  photo,}) {final _that = this;
switch (_that) {
case DescribedFoodEstimateRequest():
return described(_that.requestId,_that.text,_that.locale);case PhotoFoodEstimateRequest():
return photo(_that.requestId,_that.jpeg,_that.locale,_that.text);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( String requestId,  String text,  String locale)?  described,TResult? Function( String requestId,  Uint8List jpeg,  String locale,  String? text)?  photo,}) {final _that = this;
switch (_that) {
case DescribedFoodEstimateRequest() when described != null:
return described(_that.requestId,_that.text,_that.locale);case PhotoFoodEstimateRequest() when photo != null:
return photo(_that.requestId,_that.jpeg,_that.locale,_that.text);case _:
  return null;

}
}

}

/// @nodoc


class DescribedFoodEstimateRequest extends FoodEstimateRequest {
  const DescribedFoodEstimateRequest({required this.requestId, required this.text, required this.locale}): super._();
  

/// The meal's [PendingEstimate.id], a UUID ([isFoodEstimateRequestId]):
/// the same on every retry.
@override final  String requestId;
/// What the person typed or said.
@override final  String text;
/// The phone's locale, as a BCP 47 tag (`en-US`; Dart's `en_US` works
/// too), so amounts come back in the units people there use.
@override final  String locale;

/// Create a copy of FoodEstimateRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DescribedFoodEstimateRequestCopyWith<DescribedFoodEstimateRequest> get copyWith => _$DescribedFoodEstimateRequestCopyWithImpl<DescribedFoodEstimateRequest>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DescribedFoodEstimateRequest&&(identical(other.requestId, requestId) || other.requestId == requestId)&&(identical(other.text, text) || other.text == text)&&(identical(other.locale, locale) || other.locale == locale));
}


@override
int get hashCode {
    return Object.hash(runtimeType,requestId,text,locale);
}

@override
String toString() {
    return 'FoodEstimateRequest.described(requestId: $requestId, text: $text, locale: $locale)';
}


}

/// @nodoc
abstract mixin class $DescribedFoodEstimateRequestCopyWith<$Res> implements $FoodEstimateRequestCopyWith<$Res> {
  factory $DescribedFoodEstimateRequestCopyWith(DescribedFoodEstimateRequest value, $Res Function(DescribedFoodEstimateRequest) _then) = _$DescribedFoodEstimateRequestCopyWithImpl;
@override @useResult
$Res call({
 String requestId, String text, String locale
});




}
/// @nodoc
class _$DescribedFoodEstimateRequestCopyWithImpl<$Res>
    implements $DescribedFoodEstimateRequestCopyWith<$Res> {
  _$DescribedFoodEstimateRequestCopyWithImpl(this._self, this._then);

  final DescribedFoodEstimateRequest _self;
  final $Res Function(DescribedFoodEstimateRequest) _then;

/// Create a copy of FoodEstimateRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? requestId = null,Object? text = null,Object? locale = null,}) {
  return _then(DescribedFoodEstimateRequest(
requestId: null == requestId ? _self.requestId : requestId // ignore: cast_nullable_to_non_nullable
as String,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,locale: null == locale ? _self.locale : locale // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class PhotoFoodEstimateRequest extends FoodEstimateRequest {
  const PhotoFoodEstimateRequest({required this.requestId, required this.jpeg, required this.locale, this.text}): super._();
  

/// The meal's [PendingEstimate.id], as for a described meal.
@override final  String requestId;
/// The JPEG's bytes, at most [foodEstimateMaxPhotoBytes].
 final  Uint8List jpeg;
/// The phone's locale, as for a described meal.
@override final  String locale;
/// An optional line of text, at most [foodEstimateMaxTextChars] code
/// points.
@override final  String? text;

/// Create a copy of FoodEstimateRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PhotoFoodEstimateRequestCopyWith<PhotoFoodEstimateRequest> get copyWith => _$PhotoFoodEstimateRequestCopyWithImpl<PhotoFoodEstimateRequest>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PhotoFoodEstimateRequest&&(identical(other.requestId, requestId) || other.requestId == requestId)&&const DeepCollectionEquality().equals(other.jpeg, jpeg)&&(identical(other.locale, locale) || other.locale == locale)&&(identical(other.text, text) || other.text == text));
}


@override
int get hashCode {
    return Object.hash(runtimeType,requestId,const DeepCollectionEquality().hash(jpeg),locale,text);
}

@override
String toString() {
    return 'FoodEstimateRequest.photo(requestId: $requestId, jpeg: $jpeg, locale: $locale, text: $text)';
}


}

/// @nodoc
abstract mixin class $PhotoFoodEstimateRequestCopyWith<$Res> implements $FoodEstimateRequestCopyWith<$Res> {
  factory $PhotoFoodEstimateRequestCopyWith(PhotoFoodEstimateRequest value, $Res Function(PhotoFoodEstimateRequest) _then) = _$PhotoFoodEstimateRequestCopyWithImpl;
@override @useResult
$Res call({
 String requestId, Uint8List jpeg, String locale, String? text
});




}
/// @nodoc
class _$PhotoFoodEstimateRequestCopyWithImpl<$Res>
    implements $PhotoFoodEstimateRequestCopyWith<$Res> {
  _$PhotoFoodEstimateRequestCopyWithImpl(this._self, this._then);

  final PhotoFoodEstimateRequest _self;
  final $Res Function(PhotoFoodEstimateRequest) _then;

/// Create a copy of FoodEstimateRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? requestId = null,Object? jpeg = null,Object? locale = null,Object? text = freezed,}) {
  return _then(PhotoFoodEstimateRequest(
requestId: null == requestId ? _self.requestId : requestId // ignore: cast_nullable_to_non_nullable
as String,jpeg: null == jpeg ? _self.jpeg : jpeg // ignore: cast_nullable_to_non_nullable
as Uint8List,locale: null == locale ? _self.locale : locale // ignore: cast_nullable_to_non_nullable
as String,text: freezed == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
