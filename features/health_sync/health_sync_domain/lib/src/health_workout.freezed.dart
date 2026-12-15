// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'health_workout.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$HealthWorkout {

/// Steady's stable code for the `HKWorkoutActivityType`, lowercase
/// camelCase (`running`, `traditionalStrengthTraining`, `tennis`).
/// Unmapped types are [otherWorkoutType]. A code, once shipped, never
/// changes meaning, since a plan will link to it.
 String get activityType;/// When the workout started.
 DateTime get start;/// When it ended.
 DateTime get end;/// The workout's own duration in seconds, as Health reports it (paused
/// time is not counted), which can be less than `end - start`.
 int get durationSeconds;/// The name of the app or watch that recorded it ("Apple Watch",
/// "Strava"), or `null` when Health gave none.
 String? get sourceName;/// Active energy in kilocalories, only when the workout recorded it.
/// `null` is "not recorded", never zero.
 int? get activeKcal;
/// Create a copy of HealthWorkout
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HealthWorkoutCopyWith<HealthWorkout> get copyWith => _$HealthWorkoutCopyWithImpl<HealthWorkout>(this as HealthWorkout, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as HealthWorkout;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HealthWorkout&&(identical(other.activityType, _this.activityType) || other.activityType == _this.activityType)&&(identical(other.start, _this.start) || other.start == _this.start)&&(identical(other.end, _this.end) || other.end == _this.end)&&(identical(other.durationSeconds, _this.durationSeconds) || other.durationSeconds == _this.durationSeconds)&&(identical(other.sourceName, _this.sourceName) || other.sourceName == _this.sourceName)&&(identical(other.activeKcal, _this.activeKcal) || other.activeKcal == _this.activeKcal));
}


@override
int get hashCode {
  final _this = this as HealthWorkout;
  return Object.hash(runtimeType,_this.activityType,_this.start,_this.end,_this.durationSeconds,_this.sourceName,_this.activeKcal);
}

@override
String toString() {
  final _this = this as HealthWorkout;
  return 'HealthWorkout(activityType: ${_this.activityType}, start: ${_this.start}, end: ${_this.end}, durationSeconds: ${_this.durationSeconds}, sourceName: ${_this.sourceName}, activeKcal: ${_this.activeKcal})';
}


}

/// @nodoc
abstract mixin class $HealthWorkoutCopyWith<$Res>  {
  factory $HealthWorkoutCopyWith(HealthWorkout value, $Res Function(HealthWorkout) _then) = _$HealthWorkoutCopyWithImpl;
@useResult
$Res call({
 String activityType, DateTime start, DateTime end, int durationSeconds, String? sourceName, int? activeKcal
});




}
/// @nodoc
class _$HealthWorkoutCopyWithImpl<$Res>
    implements $HealthWorkoutCopyWith<$Res> {
  _$HealthWorkoutCopyWithImpl(this._self, this._then);

  final HealthWorkout _self;
  final $Res Function(HealthWorkout) _then;

/// Create a copy of HealthWorkout
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? activityType = null,Object? start = null,Object? end = null,Object? durationSeconds = null,Object? sourceName = freezed,Object? activeKcal = freezed,}) {
  return _then(HealthWorkout(
activityType: null == activityType ? _self.activityType : activityType // ignore: cast_nullable_to_non_nullable
as String,start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as DateTime,end: null == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as DateTime,durationSeconds: null == durationSeconds ? _self.durationSeconds : durationSeconds // ignore: cast_nullable_to_non_nullable
as int,sourceName: freezed == sourceName ? _self.sourceName : sourceName // ignore: cast_nullable_to_non_nullable
as String?,activeKcal: freezed == activeKcal ? _self.activeKcal : activeKcal // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [HealthWorkout].
extension HealthWorkoutPatterns on HealthWorkout {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _HealthWorkout value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _HealthWorkout() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _HealthWorkout value)  $default,){
final _that = this;
switch (_that) {
case _HealthWorkout():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _HealthWorkout value)?  $default,){
final _that = this;
switch (_that) {
case _HealthWorkout() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String activityType,  DateTime start,  DateTime end,  int durationSeconds,  String? sourceName,  int? activeKcal)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _HealthWorkout() when $default != null:
return $default(_that.activityType,_that.start,_that.end,_that.durationSeconds,_that.sourceName,_that.activeKcal);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String activityType,  DateTime start,  DateTime end,  int durationSeconds,  String? sourceName,  int? activeKcal)  $default,) {final _that = this;
switch (_that) {
case _HealthWorkout():
return $default(_that.activityType,_that.start,_that.end,_that.durationSeconds,_that.sourceName,_that.activeKcal);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String activityType,  DateTime start,  DateTime end,  int durationSeconds,  String? sourceName,  int? activeKcal)?  $default,) {final _that = this;
switch (_that) {
case _HealthWorkout() when $default != null:
return $default(_that.activityType,_that.start,_that.end,_that.durationSeconds,_that.sourceName,_that.activeKcal);case _:
  return null;

}
}

}

/// @nodoc


class _HealthWorkout extends HealthWorkout {
  const _HealthWorkout({required this.activityType, required this.start, required this.end, required this.durationSeconds, this.sourceName, this.activeKcal}): super._();
  

/// Steady's stable code for the `HKWorkoutActivityType`, lowercase
/// camelCase (`running`, `traditionalStrengthTraining`, `tennis`).
/// Unmapped types are [otherWorkoutType]. A code, once shipped, never
/// changes meaning, since a plan will link to it.
@override final  String activityType;
/// When the workout started.
@override final  DateTime start;
/// When it ended.
@override final  DateTime end;
/// The workout's own duration in seconds, as Health reports it (paused
/// time is not counted), which can be less than `end - start`.
@override final  int durationSeconds;
/// The name of the app or watch that recorded it ("Apple Watch",
/// "Strava"), or `null` when Health gave none.
@override final  String? sourceName;
/// Active energy in kilocalories, only when the workout recorded it.
/// `null` is "not recorded", never zero.
@override final  int? activeKcal;

/// Create a copy of HealthWorkout
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HealthWorkoutCopyWith<_HealthWorkout> get copyWith => __$HealthWorkoutCopyWithImpl<_HealthWorkout>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HealthWorkout&&(identical(other.activityType, activityType) || other.activityType == activityType)&&(identical(other.start, start) || other.start == start)&&(identical(other.end, end) || other.end == end)&&(identical(other.durationSeconds, durationSeconds) || other.durationSeconds == durationSeconds)&&(identical(other.sourceName, sourceName) || other.sourceName == sourceName)&&(identical(other.activeKcal, activeKcal) || other.activeKcal == activeKcal));
}


@override
int get hashCode {
    return Object.hash(runtimeType,activityType,start,end,durationSeconds,sourceName,activeKcal);
}

@override
String toString() {
    return 'HealthWorkout(activityType: $activityType, start: $start, end: $end, durationSeconds: $durationSeconds, sourceName: $sourceName, activeKcal: $activeKcal)';
}


}

/// @nodoc
abstract mixin class _$HealthWorkoutCopyWith<$Res> implements $HealthWorkoutCopyWith<$Res> {
  factory _$HealthWorkoutCopyWith(_HealthWorkout value, $Res Function(_HealthWorkout) _then) = __$HealthWorkoutCopyWithImpl;
@override @useResult
$Res call({
 String activityType, DateTime start, DateTime end, int durationSeconds, String? sourceName, int? activeKcal
});




}
/// @nodoc
class __$HealthWorkoutCopyWithImpl<$Res>
    implements _$HealthWorkoutCopyWith<$Res> {
  __$HealthWorkoutCopyWithImpl(this._self, this._then);

  final _HealthWorkout _self;
  final $Res Function(_HealthWorkout) _then;

/// Create a copy of HealthWorkout
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? activityType = null,Object? start = null,Object? end = null,Object? durationSeconds = null,Object? sourceName = freezed,Object? activeKcal = freezed,}) {
  return _then(_HealthWorkout(
activityType: null == activityType ? _self.activityType : activityType // ignore: cast_nullable_to_non_nullable
as String,start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as DateTime,end: null == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as DateTime,durationSeconds: null == durationSeconds ? _self.durationSeconds : durationSeconds // ignore: cast_nullable_to_non_nullable
as int,sourceName: freezed == sourceName ? _self.sourceName : sourceName // ignore: cast_nullable_to_non_nullable
as String?,activeKcal: freezed == activeKcal ? _self.activeKcal : activeKcal // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

/// @nodoc
mixin _$RecordedWorkoutType {

/// A [HealthWorkout.activityType] code.
 String get activityType;/// How many workouts of this type were recorded, at least 1.
 int get count;
/// Create a copy of RecordedWorkoutType
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RecordedWorkoutTypeCopyWith<RecordedWorkoutType> get copyWith => _$RecordedWorkoutTypeCopyWithImpl<RecordedWorkoutType>(this as RecordedWorkoutType, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RecordedWorkoutType;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RecordedWorkoutType&&(identical(other.activityType, _this.activityType) || other.activityType == _this.activityType)&&(identical(other.count, _this.count) || other.count == _this.count));
}


@override
int get hashCode {
  final _this = this as RecordedWorkoutType;
  return Object.hash(runtimeType,_this.activityType,_this.count);
}

@override
String toString() {
  final _this = this as RecordedWorkoutType;
  return 'RecordedWorkoutType(activityType: ${_this.activityType}, count: ${_this.count})';
}


}

/// @nodoc
abstract mixin class $RecordedWorkoutTypeCopyWith<$Res>  {
  factory $RecordedWorkoutTypeCopyWith(RecordedWorkoutType value, $Res Function(RecordedWorkoutType) _then) = _$RecordedWorkoutTypeCopyWithImpl;
@useResult
$Res call({
 String activityType, int count
});




}
/// @nodoc
class _$RecordedWorkoutTypeCopyWithImpl<$Res>
    implements $RecordedWorkoutTypeCopyWith<$Res> {
  _$RecordedWorkoutTypeCopyWithImpl(this._self, this._then);

  final RecordedWorkoutType _self;
  final $Res Function(RecordedWorkoutType) _then;

/// Create a copy of RecordedWorkoutType
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? activityType = null,Object? count = null,}) {
  return _then(RecordedWorkoutType(
activityType: null == activityType ? _self.activityType : activityType // ignore: cast_nullable_to_non_nullable
as String,count: null == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [RecordedWorkoutType].
extension RecordedWorkoutTypePatterns on RecordedWorkoutType {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RecordedWorkoutType value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RecordedWorkoutType() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RecordedWorkoutType value)  $default,){
final _that = this;
switch (_that) {
case _RecordedWorkoutType():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RecordedWorkoutType value)?  $default,){
final _that = this;
switch (_that) {
case _RecordedWorkoutType() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String activityType,  int count)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RecordedWorkoutType() when $default != null:
return $default(_that.activityType,_that.count);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String activityType,  int count)  $default,) {final _that = this;
switch (_that) {
case _RecordedWorkoutType():
return $default(_that.activityType,_that.count);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String activityType,  int count)?  $default,) {final _that = this;
switch (_that) {
case _RecordedWorkoutType() when $default != null:
return $default(_that.activityType,_that.count);case _:
  return null;

}
}

}

/// @nodoc


class _RecordedWorkoutType implements RecordedWorkoutType {
  const _RecordedWorkoutType({required this.activityType, required this.count});
  

/// A [HealthWorkout.activityType] code.
@override final  String activityType;
/// How many workouts of this type were recorded, at least 1.
@override final  int count;

/// Create a copy of RecordedWorkoutType
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RecordedWorkoutTypeCopyWith<_RecordedWorkoutType> get copyWith => __$RecordedWorkoutTypeCopyWithImpl<_RecordedWorkoutType>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RecordedWorkoutType&&(identical(other.activityType, activityType) || other.activityType == activityType)&&(identical(other.count, count) || other.count == count));
}


@override
int get hashCode {
    return Object.hash(runtimeType,activityType,count);
}

@override
String toString() {
    return 'RecordedWorkoutType(activityType: $activityType, count: $count)';
}


}

/// @nodoc
abstract mixin class _$RecordedWorkoutTypeCopyWith<$Res> implements $RecordedWorkoutTypeCopyWith<$Res> {
  factory _$RecordedWorkoutTypeCopyWith(_RecordedWorkoutType value, $Res Function(_RecordedWorkoutType) _then) = __$RecordedWorkoutTypeCopyWithImpl;
@override @useResult
$Res call({
 String activityType, int count
});




}
/// @nodoc
class __$RecordedWorkoutTypeCopyWithImpl<$Res>
    implements _$RecordedWorkoutTypeCopyWith<$Res> {
  __$RecordedWorkoutTypeCopyWithImpl(this._self, this._then);

  final _RecordedWorkoutType _self;
  final $Res Function(_RecordedWorkoutType) _then;

/// Create a copy of RecordedWorkoutType
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? activityType = null,Object? count = null,}) {
  return _then(_RecordedWorkoutType(
activityType: null == activityType ? _self.activityType : activityType // ignore: cast_nullable_to_non_nullable
as String,count: null == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
