// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'logged_workout.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$LoggedWorkout {

/// Stable for its life ([newLoggedWorkoutId]): undo and delete use it.
 String get id;/// The day it was done, at local midnight.
 DateTime get date;/// What the person called it: a plan item's name, an activity from
/// onboarding, a Health workout type's name, or their own words.
 String get name;/// When it was logged.
 DateTime get loggedAt;/// The plan item it counts toward, if the person picked one. `null`
/// once that item leaves the plan: it then counts under "Other".
 String? get planItemId;/// The Health workout type code it was picked as, if any (`running`).
/// With no [planItemId], it counts toward the item that type is linked
/// to.
 String? get activityType;/// How long it took, if the person said: 1 to [loggedWorkoutMaxMinutes].
 int? get minutes;
/// Create a copy of LoggedWorkout
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LoggedWorkoutCopyWith<LoggedWorkout> get copyWith => _$LoggedWorkoutCopyWithImpl<LoggedWorkout>(this as LoggedWorkout, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LoggedWorkout;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LoggedWorkout&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.date, _this.date) || other.date == _this.date)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.loggedAt, _this.loggedAt) || other.loggedAt == _this.loggedAt)&&(identical(other.planItemId, _this.planItemId) || other.planItemId == _this.planItemId)&&(identical(other.activityType, _this.activityType) || other.activityType == _this.activityType)&&(identical(other.minutes, _this.minutes) || other.minutes == _this.minutes));
}


@override
int get hashCode {
  final _this = this as LoggedWorkout;
  return Object.hash(runtimeType,_this.id,_this.date,_this.name,_this.loggedAt,_this.planItemId,_this.activityType,_this.minutes);
}

@override
String toString() {
  final _this = this as LoggedWorkout;
  return 'LoggedWorkout(id: ${_this.id}, date: ${_this.date}, name: ${_this.name}, loggedAt: ${_this.loggedAt}, planItemId: ${_this.planItemId}, activityType: ${_this.activityType}, minutes: ${_this.minutes})';
}


}

/// @nodoc
abstract mixin class $LoggedWorkoutCopyWith<$Res>  {
  factory $LoggedWorkoutCopyWith(LoggedWorkout value, $Res Function(LoggedWorkout) _then) = _$LoggedWorkoutCopyWithImpl;
@useResult
$Res call({
 String id, DateTime date, String name, DateTime loggedAt, String? planItemId, String? activityType, int? minutes
});




}
/// @nodoc
class _$LoggedWorkoutCopyWithImpl<$Res>
    implements $LoggedWorkoutCopyWith<$Res> {
  _$LoggedWorkoutCopyWithImpl(this._self, this._then);

  final LoggedWorkout _self;
  final $Res Function(LoggedWorkout) _then;

/// Create a copy of LoggedWorkout
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? date = null,Object? name = null,Object? loggedAt = null,Object? planItemId = freezed,Object? activityType = freezed,Object? minutes = freezed,}) {
  return _then(LoggedWorkout(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,loggedAt: null == loggedAt ? _self.loggedAt : loggedAt // ignore: cast_nullable_to_non_nullable
as DateTime,planItemId: freezed == planItemId ? _self.planItemId : planItemId // ignore: cast_nullable_to_non_nullable
as String?,activityType: freezed == activityType ? _self.activityType : activityType // ignore: cast_nullable_to_non_nullable
as String?,minutes: freezed == minutes ? _self.minutes : minutes // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [LoggedWorkout].
extension LoggedWorkoutPatterns on LoggedWorkout {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LoggedWorkout value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LoggedWorkout() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LoggedWorkout value)  $default,){
final _that = this;
switch (_that) {
case _LoggedWorkout():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LoggedWorkout value)?  $default,){
final _that = this;
switch (_that) {
case _LoggedWorkout() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  DateTime date,  String name,  DateTime loggedAt,  String? planItemId,  String? activityType,  int? minutes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LoggedWorkout() when $default != null:
return $default(_that.id,_that.date,_that.name,_that.loggedAt,_that.planItemId,_that.activityType,_that.minutes);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  DateTime date,  String name,  DateTime loggedAt,  String? planItemId,  String? activityType,  int? minutes)  $default,) {final _that = this;
switch (_that) {
case _LoggedWorkout():
return $default(_that.id,_that.date,_that.name,_that.loggedAt,_that.planItemId,_that.activityType,_that.minutes);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  DateTime date,  String name,  DateTime loggedAt,  String? planItemId,  String? activityType,  int? minutes)?  $default,) {final _that = this;
switch (_that) {
case _LoggedWorkout() when $default != null:
return $default(_that.id,_that.date,_that.name,_that.loggedAt,_that.planItemId,_that.activityType,_that.minutes);case _:
  return null;

}
}

}

/// @nodoc


class _LoggedWorkout extends LoggedWorkout {
  const _LoggedWorkout({required this.id, required this.date, required this.name, required this.loggedAt, this.planItemId, this.activityType, this.minutes}): super._();
  

/// Stable for its life ([newLoggedWorkoutId]): undo and delete use it.
@override final  String id;
/// The day it was done, at local midnight.
@override final  DateTime date;
/// What the person called it: a plan item's name, an activity from
/// onboarding, a Health workout type's name, or their own words.
@override final  String name;
/// When it was logged.
@override final  DateTime loggedAt;
/// The plan item it counts toward, if the person picked one. `null`
/// once that item leaves the plan: it then counts under "Other".
@override final  String? planItemId;
/// The Health workout type code it was picked as, if any (`running`).
/// With no [planItemId], it counts toward the item that type is linked
/// to.
@override final  String? activityType;
/// How long it took, if the person said: 1 to [loggedWorkoutMaxMinutes].
@override final  int? minutes;

/// Create a copy of LoggedWorkout
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LoggedWorkoutCopyWith<_LoggedWorkout> get copyWith => __$LoggedWorkoutCopyWithImpl<_LoggedWorkout>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LoggedWorkout&&(identical(other.id, id) || other.id == id)&&(identical(other.date, date) || other.date == date)&&(identical(other.name, name) || other.name == name)&&(identical(other.loggedAt, loggedAt) || other.loggedAt == loggedAt)&&(identical(other.planItemId, planItemId) || other.planItemId == planItemId)&&(identical(other.activityType, activityType) || other.activityType == activityType)&&(identical(other.minutes, minutes) || other.minutes == minutes));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,date,name,loggedAt,planItemId,activityType,minutes);
}

@override
String toString() {
    return 'LoggedWorkout(id: $id, date: $date, name: $name, loggedAt: $loggedAt, planItemId: $planItemId, activityType: $activityType, minutes: $minutes)';
}


}

/// @nodoc
abstract mixin class _$LoggedWorkoutCopyWith<$Res> implements $LoggedWorkoutCopyWith<$Res> {
  factory _$LoggedWorkoutCopyWith(_LoggedWorkout value, $Res Function(_LoggedWorkout) _then) = __$LoggedWorkoutCopyWithImpl;
@override @useResult
$Res call({
 String id, DateTime date, String name, DateTime loggedAt, String? planItemId, String? activityType, int? minutes
});




}
/// @nodoc
class __$LoggedWorkoutCopyWithImpl<$Res>
    implements _$LoggedWorkoutCopyWith<$Res> {
  __$LoggedWorkoutCopyWithImpl(this._self, this._then);

  final _LoggedWorkout _self;
  final $Res Function(_LoggedWorkout) _then;

/// Create a copy of LoggedWorkout
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? date = null,Object? name = null,Object? loggedAt = null,Object? planItemId = freezed,Object? activityType = freezed,Object? minutes = freezed,}) {
  return _then(_LoggedWorkout(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,loggedAt: null == loggedAt ? _self.loggedAt : loggedAt // ignore: cast_nullable_to_non_nullable
as DateTime,planItemId: freezed == planItemId ? _self.planItemId : planItemId // ignore: cast_nullable_to_non_nullable
as String?,activityType: freezed == activityType ? _self.activityType : activityType // ignore: cast_nullable_to_non_nullable
as String?,minutes: freezed == minutes ? _self.minutes : minutes // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
