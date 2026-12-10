// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pending_estimate.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PendingEstimate {

/// Unique, made by the store: a random UUID. Also names the photo
/// waiting in caches, and is the estimate's `requestId`
/// ([estimateRequest]), so every retry of it is one estimate to the
/// proxy.
 String get id;/// When the meal was taken or described, in UTC (stores keep it so;
/// show it with `toLocal()`): the row's time, and the start of its
/// [pendingEstimateLifetime].
 DateTime get createdAt;/// A photo or a description: which limit it counts against.
 FoodEstimateKind get kind;/// The phone's locale when it was logged, for sending it again.
 String get locale;/// Where it is.
 PendingEstimateState get state;/// The text the person typed or said (with a photo, the optional line),
/// or `null`.
 String? get text;/// The estimate, once [state] is `ready` or later.
 FoodEstimate? get estimate;
/// Create a copy of PendingEstimate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PendingEstimateCopyWith<PendingEstimate> get copyWith => _$PendingEstimateCopyWithImpl<PendingEstimate>(this as PendingEstimate, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PendingEstimate;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PendingEstimate&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.locale, _this.locale) || other.locale == _this.locale)&&(identical(other.state, _this.state) || other.state == _this.state)&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.estimate, _this.estimate) || other.estimate == _this.estimate));
}


@override
int get hashCode {
  final _this = this as PendingEstimate;
  return Object.hash(runtimeType,_this.id,_this.createdAt,_this.kind,_this.locale,_this.state,_this.text,_this.estimate);
}

@override
String toString() {
  final _this = this as PendingEstimate;
  return 'PendingEstimate(id: ${_this.id}, createdAt: ${_this.createdAt}, kind: ${_this.kind}, locale: ${_this.locale}, state: ${_this.state}, text: ${_this.text}, estimate: ${_this.estimate})';
}


}

/// @nodoc
abstract mixin class $PendingEstimateCopyWith<$Res>  {
  factory $PendingEstimateCopyWith(PendingEstimate value, $Res Function(PendingEstimate) _then) = _$PendingEstimateCopyWithImpl;
@useResult
$Res call({
 String id, DateTime createdAt, FoodEstimateKind kind, String locale, PendingEstimateState state, String? text, FoodEstimate? estimate
});


$FoodEstimateCopyWith<$Res>? get estimate;

}
/// @nodoc
class _$PendingEstimateCopyWithImpl<$Res>
    implements $PendingEstimateCopyWith<$Res> {
  _$PendingEstimateCopyWithImpl(this._self, this._then);

  final PendingEstimate _self;
  final $Res Function(PendingEstimate) _then;

/// Create a copy of PendingEstimate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? createdAt = null,Object? kind = null,Object? locale = null,Object? state = null,Object? text = freezed,Object? estimate = freezed,}) {
  return _then(PendingEstimate(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as FoodEstimateKind,locale: null == locale ? _self.locale : locale // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as PendingEstimateState,text: freezed == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String?,estimate: freezed == estimate ? _self.estimate : estimate // ignore: cast_nullable_to_non_nullable
as FoodEstimate?,
  ));
}
/// Create a copy of PendingEstimate
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FoodEstimateCopyWith<$Res>? get estimate {
    if (_self.estimate == null) {
    return null;
  }

  return $FoodEstimateCopyWith<$Res>(_self.estimate!, (value) {
    return _then(_self.copyWith(estimate: value));
  });
}
}


/// Adds pattern-matching-related methods to [PendingEstimate].
extension PendingEstimatePatterns on PendingEstimate {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PendingEstimate value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PendingEstimate() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PendingEstimate value)  $default,){
final _that = this;
switch (_that) {
case _PendingEstimate():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PendingEstimate value)?  $default,){
final _that = this;
switch (_that) {
case _PendingEstimate() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  DateTime createdAt,  FoodEstimateKind kind,  String locale,  PendingEstimateState state,  String? text,  FoodEstimate? estimate)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PendingEstimate() when $default != null:
return $default(_that.id,_that.createdAt,_that.kind,_that.locale,_that.state,_that.text,_that.estimate);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  DateTime createdAt,  FoodEstimateKind kind,  String locale,  PendingEstimateState state,  String? text,  FoodEstimate? estimate)  $default,) {final _that = this;
switch (_that) {
case _PendingEstimate():
return $default(_that.id,_that.createdAt,_that.kind,_that.locale,_that.state,_that.text,_that.estimate);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  DateTime createdAt,  FoodEstimateKind kind,  String locale,  PendingEstimateState state,  String? text,  FoodEstimate? estimate)?  $default,) {final _that = this;
switch (_that) {
case _PendingEstimate() when $default != null:
return $default(_that.id,_that.createdAt,_that.kind,_that.locale,_that.state,_that.text,_that.estimate);case _:
  return null;

}
}

}

/// @nodoc


class _PendingEstimate extends PendingEstimate {
  const _PendingEstimate({required this.id, required this.createdAt, required this.kind, required this.locale, required this.state, this.text, this.estimate}): super._();
  

/// Unique, made by the store: a random UUID. Also names the photo
/// waiting in caches, and is the estimate's `requestId`
/// ([estimateRequest]), so every retry of it is one estimate to the
/// proxy.
@override final  String id;
/// When the meal was taken or described, in UTC (stores keep it so;
/// show it with `toLocal()`): the row's time, and the start of its
/// [pendingEstimateLifetime].
@override final  DateTime createdAt;
/// A photo or a description: which limit it counts against.
@override final  FoodEstimateKind kind;
/// The phone's locale when it was logged, for sending it again.
@override final  String locale;
/// Where it is.
@override final  PendingEstimateState state;
/// The text the person typed or said (with a photo, the optional line),
/// or `null`.
@override final  String? text;
/// The estimate, once [state] is `ready` or later.
@override final  FoodEstimate? estimate;

/// Create a copy of PendingEstimate
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PendingEstimateCopyWith<_PendingEstimate> get copyWith => __$PendingEstimateCopyWithImpl<_PendingEstimate>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PendingEstimate&&(identical(other.id, id) || other.id == id)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.locale, locale) || other.locale == locale)&&(identical(other.state, state) || other.state == state)&&(identical(other.text, text) || other.text == text)&&(identical(other.estimate, estimate) || other.estimate == estimate));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,createdAt,kind,locale,state,text,estimate);
}

@override
String toString() {
    return 'PendingEstimate(id: $id, createdAt: $createdAt, kind: $kind, locale: $locale, state: $state, text: $text, estimate: $estimate)';
}


}

/// @nodoc
abstract mixin class _$PendingEstimateCopyWith<$Res> implements $PendingEstimateCopyWith<$Res> {
  factory _$PendingEstimateCopyWith(_PendingEstimate value, $Res Function(_PendingEstimate) _then) = __$PendingEstimateCopyWithImpl;
@override @useResult
$Res call({
 String id, DateTime createdAt, FoodEstimateKind kind, String locale, PendingEstimateState state, String? text, FoodEstimate? estimate
});


@override $FoodEstimateCopyWith<$Res>? get estimate;

}
/// @nodoc
class __$PendingEstimateCopyWithImpl<$Res>
    implements _$PendingEstimateCopyWith<$Res> {
  __$PendingEstimateCopyWithImpl(this._self, this._then);

  final _PendingEstimate _self;
  final $Res Function(_PendingEstimate) _then;

/// Create a copy of PendingEstimate
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? createdAt = null,Object? kind = null,Object? locale = null,Object? state = null,Object? text = freezed,Object? estimate = freezed,}) {
  return _then(_PendingEstimate(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as FoodEstimateKind,locale: null == locale ? _self.locale : locale // ignore: cast_nullable_to_non_nullable
as String,state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as PendingEstimateState,text: freezed == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String?,estimate: freezed == estimate ? _self.estimate : estimate // ignore: cast_nullable_to_non_nullable
as FoodEstimate?,
  ));
}

/// Create a copy of PendingEstimate
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FoodEstimateCopyWith<$Res>? get estimate {
    if (_self.estimate == null) {
    return null;
  }

  return $FoodEstimateCopyWith<$Res>(_self.estimate!, (value) {
    return _then(_self.copyWith(estimate: value));
  });
}
}

// dart format on
