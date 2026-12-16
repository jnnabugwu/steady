// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'dance_recording.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DancePlacement {

 double get x; double get y; double get height;
/// Create a copy of DancePlacement
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DancePlacementCopyWith<DancePlacement> get copyWith => _$DancePlacementCopyWithImpl<DancePlacement>(this as DancePlacement, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DancePlacement;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DancePlacement&&(identical(other.x, _this.x) || other.x == _this.x)&&(identical(other.y, _this.y) || other.y == _this.y)&&(identical(other.height, _this.height) || other.height == _this.height));
}


@override
int get hashCode {
  final _this = this as DancePlacement;
  return Object.hash(runtimeType,_this.x,_this.y,_this.height);
}

@override
String toString() {
  final _this = this as DancePlacement;
  return 'DancePlacement(x: ${_this.x}, y: ${_this.y}, height: ${_this.height})';
}


}

/// @nodoc
abstract mixin class $DancePlacementCopyWith<$Res>  {
  factory $DancePlacementCopyWith(DancePlacement value, $Res Function(DancePlacement) _then) = _$DancePlacementCopyWithImpl;
@useResult
$Res call({
 double x, double y, double height
});




}
/// @nodoc
class _$DancePlacementCopyWithImpl<$Res>
    implements $DancePlacementCopyWith<$Res> {
  _$DancePlacementCopyWithImpl(this._self, this._then);

  final DancePlacement _self;
  final $Res Function(DancePlacement) _then;

/// Create a copy of DancePlacement
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? x = null,Object? y = null,Object? height = null,}) {
  return _then(DancePlacement(
x: null == x ? _self.x : x // ignore: cast_nullable_to_non_nullable
as double,y: null == y ? _self.y : y // ignore: cast_nullable_to_non_nullable
as double,height: null == height ? _self.height : height // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [DancePlacement].
extension DancePlacementPatterns on DancePlacement {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DancePlacement value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DancePlacement() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DancePlacement value)  $default,){
final _that = this;
switch (_that) {
case _DancePlacement():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DancePlacement value)?  $default,){
final _that = this;
switch (_that) {
case _DancePlacement() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( double x,  double y,  double height)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DancePlacement() when $default != null:
return $default(_that.x,_that.y,_that.height);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( double x,  double y,  double height)  $default,) {final _that = this;
switch (_that) {
case _DancePlacement():
return $default(_that.x,_that.y,_that.height);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( double x,  double y,  double height)?  $default,) {final _that = this;
switch (_that) {
case _DancePlacement() when $default != null:
return $default(_that.x,_that.y,_that.height);case _:
  return null;

}
}

}

/// @nodoc


class _DancePlacement extends DancePlacement {
  const _DancePlacement({this.x = 0.62, this.y = 0.74, this.height = 0.2}): super._();
  

@override@JsonKey() final  double x;
@override@JsonKey() final  double y;
@override@JsonKey() final  double height;

/// Create a copy of DancePlacement
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DancePlacementCopyWith<_DancePlacement> get copyWith => __$DancePlacementCopyWithImpl<_DancePlacement>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DancePlacement&&(identical(other.x, x) || other.x == x)&&(identical(other.y, y) || other.y == y)&&(identical(other.height, height) || other.height == height));
}


@override
int get hashCode {
    return Object.hash(runtimeType,x,y,height);
}

@override
String toString() {
    return 'DancePlacement(x: $x, y: $y, height: $height)';
}


}

/// @nodoc
abstract mixin class _$DancePlacementCopyWith<$Res> implements $DancePlacementCopyWith<$Res> {
  factory _$DancePlacementCopyWith(_DancePlacement value, $Res Function(_DancePlacement) _then) = __$DancePlacementCopyWithImpl;
@override @useResult
$Res call({
 double x, double y, double height
});




}
/// @nodoc
class __$DancePlacementCopyWithImpl<$Res>
    implements _$DancePlacementCopyWith<$Res> {
  __$DancePlacementCopyWithImpl(this._self, this._then);

  final _DancePlacement _self;
  final $Res Function(_DancePlacement) _then;

/// Create a copy of DancePlacement
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? x = null,Object? y = null,Object? height = null,}) {
  return _then(_DancePlacement(
x: null == x ? _self.x : x // ignore: cast_nullable_to_non_nullable
as double,y: null == y ? _self.y : y // ignore: cast_nullable_to_non_nullable
as double,height: null == height ? _self.height : height // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

/// @nodoc
mixin _$DanceRecording {

 String get path; int get seconds; bool get sound; DanceLens get lens; DancePlacement get placement; DanceSource get source;
/// Create a copy of DanceRecording
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DanceRecordingCopyWith<DanceRecording> get copyWith => _$DanceRecordingCopyWithImpl<DanceRecording>(this as DanceRecording, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DanceRecording;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DanceRecording&&(identical(other.path, _this.path) || other.path == _this.path)&&(identical(other.seconds, _this.seconds) || other.seconds == _this.seconds)&&(identical(other.sound, _this.sound) || other.sound == _this.sound)&&(identical(other.lens, _this.lens) || other.lens == _this.lens)&&(identical(other.placement, _this.placement) || other.placement == _this.placement)&&(identical(other.source, _this.source) || other.source == _this.source));
}


@override
int get hashCode {
  final _this = this as DanceRecording;
  return Object.hash(runtimeType,_this.path,_this.seconds,_this.sound,_this.lens,_this.placement,_this.source);
}

@override
String toString() {
  final _this = this as DanceRecording;
  return 'DanceRecording(path: ${_this.path}, seconds: ${_this.seconds}, sound: ${_this.sound}, lens: ${_this.lens}, placement: ${_this.placement}, source: ${_this.source})';
}


}

/// @nodoc
abstract mixin class $DanceRecordingCopyWith<$Res>  {
  factory $DanceRecordingCopyWith(DanceRecording value, $Res Function(DanceRecording) _then) = _$DanceRecordingCopyWithImpl;
@useResult
$Res call({
 String path, int seconds, bool sound, DanceLens lens, DancePlacement placement, DanceSource source
});


$DancePlacementCopyWith<$Res> get placement;

}
/// @nodoc
class _$DanceRecordingCopyWithImpl<$Res>
    implements $DanceRecordingCopyWith<$Res> {
  _$DanceRecordingCopyWithImpl(this._self, this._then);

  final DanceRecording _self;
  final $Res Function(DanceRecording) _then;

/// Create a copy of DanceRecording
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? path = null,Object? seconds = null,Object? sound = null,Object? lens = null,Object? placement = null,Object? source = null,}) {
  return _then(DanceRecording(
path: null == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String,seconds: null == seconds ? _self.seconds : seconds // ignore: cast_nullable_to_non_nullable
as int,sound: null == sound ? _self.sound : sound // ignore: cast_nullable_to_non_nullable
as bool,lens: null == lens ? _self.lens : lens // ignore: cast_nullable_to_non_nullable
as DanceLens,placement: null == placement ? _self.placement : placement // ignore: cast_nullable_to_non_nullable
as DancePlacement,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DanceSource,
  ));
}
/// Create a copy of DanceRecording
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DancePlacementCopyWith<$Res> get placement {
  
  return $DancePlacementCopyWith<$Res>(_self.placement, (value) {
    return _then(_self.copyWith(placement: value));
  });
}
}


/// Adds pattern-matching-related methods to [DanceRecording].
extension DanceRecordingPatterns on DanceRecording {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DanceRecording value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DanceRecording() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DanceRecording value)  $default,){
final _that = this;
switch (_that) {
case _DanceRecording():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DanceRecording value)?  $default,){
final _that = this;
switch (_that) {
case _DanceRecording() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String path,  int seconds,  bool sound,  DanceLens lens,  DancePlacement placement,  DanceSource source)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DanceRecording() when $default != null:
return $default(_that.path,_that.seconds,_that.sound,_that.lens,_that.placement,_that.source);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String path,  int seconds,  bool sound,  DanceLens lens,  DancePlacement placement,  DanceSource source)  $default,) {final _that = this;
switch (_that) {
case _DanceRecording():
return $default(_that.path,_that.seconds,_that.sound,_that.lens,_that.placement,_that.source);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String path,  int seconds,  bool sound,  DanceLens lens,  DancePlacement placement,  DanceSource source)?  $default,) {final _that = this;
switch (_that) {
case _DanceRecording() when $default != null:
return $default(_that.path,_that.seconds,_that.sound,_that.lens,_that.placement,_that.source);case _:
  return null;

}
}

}

/// @nodoc


class _DanceRecording implements DanceRecording {
  const _DanceRecording({required this.path, required this.seconds, required this.sound, required this.lens, required this.placement, this.source = DanceSource.filmed});
  

@override final  String path;
@override final  int seconds;
@override final  bool sound;
@override final  DanceLens lens;
@override final  DancePlacement placement;
@override@JsonKey() final  DanceSource source;

/// Create a copy of DanceRecording
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DanceRecordingCopyWith<_DanceRecording> get copyWith => __$DanceRecordingCopyWithImpl<_DanceRecording>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DanceRecording&&(identical(other.path, path) || other.path == path)&&(identical(other.seconds, seconds) || other.seconds == seconds)&&(identical(other.sound, sound) || other.sound == sound)&&(identical(other.lens, lens) || other.lens == lens)&&(identical(other.placement, placement) || other.placement == placement)&&(identical(other.source, source) || other.source == source));
}


@override
int get hashCode {
    return Object.hash(runtimeType,path,seconds,sound,lens,placement,source);
}

@override
String toString() {
    return 'DanceRecording(path: $path, seconds: $seconds, sound: $sound, lens: $lens, placement: $placement, source: $source)';
}


}

/// @nodoc
abstract mixin class _$DanceRecordingCopyWith<$Res> implements $DanceRecordingCopyWith<$Res> {
  factory _$DanceRecordingCopyWith(_DanceRecording value, $Res Function(_DanceRecording) _then) = __$DanceRecordingCopyWithImpl;
@override @useResult
$Res call({
 String path, int seconds, bool sound, DanceLens lens, DancePlacement placement, DanceSource source
});


@override $DancePlacementCopyWith<$Res> get placement;

}
/// @nodoc
class __$DanceRecordingCopyWithImpl<$Res>
    implements _$DanceRecordingCopyWith<$Res> {
  __$DanceRecordingCopyWithImpl(this._self, this._then);

  final _DanceRecording _self;
  final $Res Function(_DanceRecording) _then;

/// Create a copy of DanceRecording
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? path = null,Object? seconds = null,Object? sound = null,Object? lens = null,Object? placement = null,Object? source = null,}) {
  return _then(_DanceRecording(
path: null == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String,seconds: null == seconds ? _self.seconds : seconds // ignore: cast_nullable_to_non_nullable
as int,sound: null == sound ? _self.sound : sound // ignore: cast_nullable_to_non_nullable
as bool,lens: null == lens ? _self.lens : lens // ignore: cast_nullable_to_non_nullable
as DanceLens,placement: null == placement ? _self.placement : placement // ignore: cast_nullable_to_non_nullable
as DancePlacement,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DanceSource,
  ));
}

/// Create a copy of DanceRecording
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DancePlacementCopyWith<$Res> get placement {
  
  return $DancePlacementCopyWith<$Res>(_self.placement, (value) {
    return _then(_self.copyWith(placement: value));
  });
}
}

// dart format on
