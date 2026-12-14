// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'workout_reminder_settings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$WorkoutReminderSettings {

 bool get morningEnabled; int get morningHour; int get morningMinute; bool get eveningEnabled; int get eveningHour; int get eveningMinute;
/// Create a copy of WorkoutReminderSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkoutReminderSettingsCopyWith<WorkoutReminderSettings> get copyWith => _$WorkoutReminderSettingsCopyWithImpl<WorkoutReminderSettings>(this as WorkoutReminderSettings, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WorkoutReminderSettings;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkoutReminderSettings&&(identical(other.morningEnabled, _this.morningEnabled) || other.morningEnabled == _this.morningEnabled)&&(identical(other.morningHour, _this.morningHour) || other.morningHour == _this.morningHour)&&(identical(other.morningMinute, _this.morningMinute) || other.morningMinute == _this.morningMinute)&&(identical(other.eveningEnabled, _this.eveningEnabled) || other.eveningEnabled == _this.eveningEnabled)&&(identical(other.eveningHour, _this.eveningHour) || other.eveningHour == _this.eveningHour)&&(identical(other.eveningMinute, _this.eveningMinute) || other.eveningMinute == _this.eveningMinute));
}


@override
int get hashCode {
  final _this = this as WorkoutReminderSettings;
  return Object.hash(runtimeType,_this.morningEnabled,_this.morningHour,_this.morningMinute,_this.eveningEnabled,_this.eveningHour,_this.eveningMinute);
}

@override
String toString() {
  final _this = this as WorkoutReminderSettings;
  return 'WorkoutReminderSettings(morningEnabled: ${_this.morningEnabled}, morningHour: ${_this.morningHour}, morningMinute: ${_this.morningMinute}, eveningEnabled: ${_this.eveningEnabled}, eveningHour: ${_this.eveningHour}, eveningMinute: ${_this.eveningMinute})';
}


}

/// @nodoc
abstract mixin class $WorkoutReminderSettingsCopyWith<$Res>  {
  factory $WorkoutReminderSettingsCopyWith(WorkoutReminderSettings value, $Res Function(WorkoutReminderSettings) _then) = _$WorkoutReminderSettingsCopyWithImpl;
@useResult
$Res call({
 bool morningEnabled, int morningHour, int morningMinute, bool eveningEnabled, int eveningHour, int eveningMinute
});




}
/// @nodoc
class _$WorkoutReminderSettingsCopyWithImpl<$Res>
    implements $WorkoutReminderSettingsCopyWith<$Res> {
  _$WorkoutReminderSettingsCopyWithImpl(this._self, this._then);

  final WorkoutReminderSettings _self;
  final $Res Function(WorkoutReminderSettings) _then;

/// Create a copy of WorkoutReminderSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? morningEnabled = null,Object? morningHour = null,Object? morningMinute = null,Object? eveningEnabled = null,Object? eveningHour = null,Object? eveningMinute = null,}) {
  return _then(WorkoutReminderSettings(
morningEnabled: null == morningEnabled ? _self.morningEnabled : morningEnabled // ignore: cast_nullable_to_non_nullable
as bool,morningHour: null == morningHour ? _self.morningHour : morningHour // ignore: cast_nullable_to_non_nullable
as int,morningMinute: null == morningMinute ? _self.morningMinute : morningMinute // ignore: cast_nullable_to_non_nullable
as int,eveningEnabled: null == eveningEnabled ? _self.eveningEnabled : eveningEnabled // ignore: cast_nullable_to_non_nullable
as bool,eveningHour: null == eveningHour ? _self.eveningHour : eveningHour // ignore: cast_nullable_to_non_nullable
as int,eveningMinute: null == eveningMinute ? _self.eveningMinute : eveningMinute // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [WorkoutReminderSettings].
extension WorkoutReminderSettingsPatterns on WorkoutReminderSettings {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WorkoutReminderSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WorkoutReminderSettings() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WorkoutReminderSettings value)  $default,){
final _that = this;
switch (_that) {
case _WorkoutReminderSettings():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WorkoutReminderSettings value)?  $default,){
final _that = this;
switch (_that) {
case _WorkoutReminderSettings() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool morningEnabled,  int morningHour,  int morningMinute,  bool eveningEnabled,  int eveningHour,  int eveningMinute)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WorkoutReminderSettings() when $default != null:
return $default(_that.morningEnabled,_that.morningHour,_that.morningMinute,_that.eveningEnabled,_that.eveningHour,_that.eveningMinute);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool morningEnabled,  int morningHour,  int morningMinute,  bool eveningEnabled,  int eveningHour,  int eveningMinute)  $default,) {final _that = this;
switch (_that) {
case _WorkoutReminderSettings():
return $default(_that.morningEnabled,_that.morningHour,_that.morningMinute,_that.eveningEnabled,_that.eveningHour,_that.eveningMinute);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool morningEnabled,  int morningHour,  int morningMinute,  bool eveningEnabled,  int eveningHour,  int eveningMinute)?  $default,) {final _that = this;
switch (_that) {
case _WorkoutReminderSettings() when $default != null:
return $default(_that.morningEnabled,_that.morningHour,_that.morningMinute,_that.eveningEnabled,_that.eveningHour,_that.eveningMinute);case _:
  return null;

}
}

}

/// @nodoc


class _WorkoutReminderSettings extends WorkoutReminderSettings {
  const _WorkoutReminderSettings({required this.morningEnabled, required this.morningHour, required this.morningMinute, required this.eveningEnabled, required this.eveningHour, required this.eveningMinute}): assert(morningHour >= 0 && morningHour < 24, 'morning hour is 0 to 23'),assert(morningMinute >= 0 && morningMinute < 60, 'morning minute is 0 to 59'),assert(eveningHour >= 0 && eveningHour < 24, 'evening hour is 0 to 23'),assert(eveningMinute >= 0 && eveningMinute < 60, 'evening minute is 0 to 59'),super._();
  

@override final  bool morningEnabled;
@override final  int morningHour;
@override final  int morningMinute;
@override final  bool eveningEnabled;
@override final  int eveningHour;
@override final  int eveningMinute;

/// Create a copy of WorkoutReminderSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WorkoutReminderSettingsCopyWith<_WorkoutReminderSettings> get copyWith => __$WorkoutReminderSettingsCopyWithImpl<_WorkoutReminderSettings>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkoutReminderSettings&&(identical(other.morningEnabled, morningEnabled) || other.morningEnabled == morningEnabled)&&(identical(other.morningHour, morningHour) || other.morningHour == morningHour)&&(identical(other.morningMinute, morningMinute) || other.morningMinute == morningMinute)&&(identical(other.eveningEnabled, eveningEnabled) || other.eveningEnabled == eveningEnabled)&&(identical(other.eveningHour, eveningHour) || other.eveningHour == eveningHour)&&(identical(other.eveningMinute, eveningMinute) || other.eveningMinute == eveningMinute));
}


@override
int get hashCode {
    return Object.hash(runtimeType,morningEnabled,morningHour,morningMinute,eveningEnabled,eveningHour,eveningMinute);
}

@override
String toString() {
    return 'WorkoutReminderSettings(morningEnabled: $morningEnabled, morningHour: $morningHour, morningMinute: $morningMinute, eveningEnabled: $eveningEnabled, eveningHour: $eveningHour, eveningMinute: $eveningMinute)';
}


}

/// @nodoc
abstract mixin class _$WorkoutReminderSettingsCopyWith<$Res> implements $WorkoutReminderSettingsCopyWith<$Res> {
  factory _$WorkoutReminderSettingsCopyWith(_WorkoutReminderSettings value, $Res Function(_WorkoutReminderSettings) _then) = __$WorkoutReminderSettingsCopyWithImpl;
@override @useResult
$Res call({
 bool morningEnabled, int morningHour, int morningMinute, bool eveningEnabled, int eveningHour, int eveningMinute
});




}
/// @nodoc
class __$WorkoutReminderSettingsCopyWithImpl<$Res>
    implements _$WorkoutReminderSettingsCopyWith<$Res> {
  __$WorkoutReminderSettingsCopyWithImpl(this._self, this._then);

  final _WorkoutReminderSettings _self;
  final $Res Function(_WorkoutReminderSettings) _then;

/// Create a copy of WorkoutReminderSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? morningEnabled = null,Object? morningHour = null,Object? morningMinute = null,Object? eveningEnabled = null,Object? eveningHour = null,Object? eveningMinute = null,}) {
  return _then(_WorkoutReminderSettings(
morningEnabled: null == morningEnabled ? _self.morningEnabled : morningEnabled // ignore: cast_nullable_to_non_nullable
as bool,morningHour: null == morningHour ? _self.morningHour : morningHour // ignore: cast_nullable_to_non_nullable
as int,morningMinute: null == morningMinute ? _self.morningMinute : morningMinute // ignore: cast_nullable_to_non_nullable
as int,eveningEnabled: null == eveningEnabled ? _self.eveningEnabled : eveningEnabled // ignore: cast_nullable_to_non_nullable
as bool,eveningHour: null == eveningHour ? _self.eveningHour : eveningHour // ignore: cast_nullable_to_non_nullable
as int,eveningMinute: null == eveningMinute ? _self.eveningMinute : eveningMinute // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
