// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'workout_session.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$LiftedWeight {

 double get value; WeightUnit get unit;
/// Create a copy of LiftedWeight
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LiftedWeightCopyWith<LiftedWeight> get copyWith => _$LiftedWeightCopyWithImpl<LiftedWeight>(this as LiftedWeight, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LiftedWeight;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LiftedWeight&&(identical(other.value, _this.value) || other.value == _this.value)&&(identical(other.unit, _this.unit) || other.unit == _this.unit));
}


@override
int get hashCode {
  final _this = this as LiftedWeight;
  return Object.hash(runtimeType,_this.value,_this.unit);
}

@override
String toString() {
  final _this = this as LiftedWeight;
  return 'LiftedWeight(value: ${_this.value}, unit: ${_this.unit})';
}


}

/// @nodoc
abstract mixin class $LiftedWeightCopyWith<$Res>  {
  factory $LiftedWeightCopyWith(LiftedWeight value, $Res Function(LiftedWeight) _then) = _$LiftedWeightCopyWithImpl;
@useResult
$Res call({
 double value, WeightUnit unit
});




}
/// @nodoc
class _$LiftedWeightCopyWithImpl<$Res>
    implements $LiftedWeightCopyWith<$Res> {
  _$LiftedWeightCopyWithImpl(this._self, this._then);

  final LiftedWeight _self;
  final $Res Function(LiftedWeight) _then;

/// Create a copy of LiftedWeight
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? value = null,Object? unit = null,}) {
  return _then(LiftedWeight(
null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as double,null == unit ? _self.unit : unit // ignore: cast_nullable_to_non_nullable
as WeightUnit,
  ));
}

}


/// Adds pattern-matching-related methods to [LiftedWeight].
extension LiftedWeightPatterns on LiftedWeight {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LiftedWeight value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LiftedWeight() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LiftedWeight value)  $default,){
final _that = this;
switch (_that) {
case _LiftedWeight():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LiftedWeight value)?  $default,){
final _that = this;
switch (_that) {
case _LiftedWeight() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( double value,  WeightUnit unit)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LiftedWeight() when $default != null:
return $default(_that.value,_that.unit);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( double value,  WeightUnit unit)  $default,) {final _that = this;
switch (_that) {
case _LiftedWeight():
return $default(_that.value,_that.unit);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( double value,  WeightUnit unit)?  $default,) {final _that = this;
switch (_that) {
case _LiftedWeight() when $default != null:
return $default(_that.value,_that.unit);case _:
  return null;

}
}

}

/// @nodoc


class _LiftedWeight extends LiftedWeight {
  const _LiftedWeight(this.value, this.unit): super._();
  

@override final  double value;
@override final  WeightUnit unit;

/// Create a copy of LiftedWeight
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LiftedWeightCopyWith<_LiftedWeight> get copyWith => __$LiftedWeightCopyWithImpl<_LiftedWeight>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LiftedWeight&&(identical(other.value, value) || other.value == value)&&(identical(other.unit, unit) || other.unit == unit));
}


@override
int get hashCode {
    return Object.hash(runtimeType,value,unit);
}

@override
String toString() {
    return 'LiftedWeight(value: $value, unit: $unit)';
}


}

/// @nodoc
abstract mixin class _$LiftedWeightCopyWith<$Res> implements $LiftedWeightCopyWith<$Res> {
  factory _$LiftedWeightCopyWith(_LiftedWeight value, $Res Function(_LiftedWeight) _then) = __$LiftedWeightCopyWithImpl;
@override @useResult
$Res call({
 double value, WeightUnit unit
});




}
/// @nodoc
class __$LiftedWeightCopyWithImpl<$Res>
    implements _$LiftedWeightCopyWith<$Res> {
  __$LiftedWeightCopyWithImpl(this._self, this._then);

  final _LiftedWeight _self;
  final $Res Function(_LiftedWeight) _then;

/// Create a copy of LiftedWeight
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? value = null,Object? unit = null,}) {
  return _then(_LiftedWeight(
null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as double,null == unit ? _self.unit : unit // ignore: cast_nullable_to_non_nullable
as WeightUnit,
  ));
}


}

/// @nodoc
mixin _$LoggedSet {

/// `null` for no weight (a plank, bodyweight).
 LiftedWeight? get weight;/// How many, 1 to [loggedSetMaxReps], or `null` for a set that's ticked
/// off.
 int? get reps;
/// Create a copy of LoggedSet
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LoggedSetCopyWith<LoggedSet> get copyWith => _$LoggedSetCopyWithImpl<LoggedSet>(this as LoggedSet, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LoggedSet;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LoggedSet&&(identical(other.weight, _this.weight) || other.weight == _this.weight)&&(identical(other.reps, _this.reps) || other.reps == _this.reps));
}


@override
int get hashCode {
  final _this = this as LoggedSet;
  return Object.hash(runtimeType,_this.weight,_this.reps);
}

@override
String toString() {
  final _this = this as LoggedSet;
  return 'LoggedSet(weight: ${_this.weight}, reps: ${_this.reps})';
}


}

/// @nodoc
abstract mixin class $LoggedSetCopyWith<$Res>  {
  factory $LoggedSetCopyWith(LoggedSet value, $Res Function(LoggedSet) _then) = _$LoggedSetCopyWithImpl;
@useResult
$Res call({
 LiftedWeight? weight, int? reps
});


$LiftedWeightCopyWith<$Res>? get weight;

}
/// @nodoc
class _$LoggedSetCopyWithImpl<$Res>
    implements $LoggedSetCopyWith<$Res> {
  _$LoggedSetCopyWithImpl(this._self, this._then);

  final LoggedSet _self;
  final $Res Function(LoggedSet) _then;

/// Create a copy of LoggedSet
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? weight = freezed,Object? reps = freezed,}) {
  return _then(LoggedSet(
weight: freezed == weight ? _self.weight : weight // ignore: cast_nullable_to_non_nullable
as LiftedWeight?,reps: freezed == reps ? _self.reps : reps // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}
/// Create a copy of LoggedSet
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$LiftedWeightCopyWith<$Res>? get weight {
    if (_self.weight == null) {
    return null;
  }

  return $LiftedWeightCopyWith<$Res>(_self.weight!, (value) {
    return _then(_self.copyWith(weight: value));
  });
}
}


/// Adds pattern-matching-related methods to [LoggedSet].
extension LoggedSetPatterns on LoggedSet {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LoggedSet value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LoggedSet() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LoggedSet value)  $default,){
final _that = this;
switch (_that) {
case _LoggedSet():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LoggedSet value)?  $default,){
final _that = this;
switch (_that) {
case _LoggedSet() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( LiftedWeight? weight,  int? reps)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LoggedSet() when $default != null:
return $default(_that.weight,_that.reps);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( LiftedWeight? weight,  int? reps)  $default,) {final _that = this;
switch (_that) {
case _LoggedSet():
return $default(_that.weight,_that.reps);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( LiftedWeight? weight,  int? reps)?  $default,) {final _that = this;
switch (_that) {
case _LoggedSet() when $default != null:
return $default(_that.weight,_that.reps);case _:
  return null;

}
}

}

/// @nodoc


class _LoggedSet extends LoggedSet {
  const _LoggedSet({this.weight, this.reps}): super._();
  

/// `null` for no weight (a plank, bodyweight).
@override final  LiftedWeight? weight;
/// How many, 1 to [loggedSetMaxReps], or `null` for a set that's ticked
/// off.
@override final  int? reps;

/// Create a copy of LoggedSet
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LoggedSetCopyWith<_LoggedSet> get copyWith => __$LoggedSetCopyWithImpl<_LoggedSet>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LoggedSet&&(identical(other.weight, weight) || other.weight == weight)&&(identical(other.reps, reps) || other.reps == reps));
}


@override
int get hashCode {
    return Object.hash(runtimeType,weight,reps);
}

@override
String toString() {
    return 'LoggedSet(weight: $weight, reps: $reps)';
}


}

/// @nodoc
abstract mixin class _$LoggedSetCopyWith<$Res> implements $LoggedSetCopyWith<$Res> {
  factory _$LoggedSetCopyWith(_LoggedSet value, $Res Function(_LoggedSet) _then) = __$LoggedSetCopyWithImpl;
@override @useResult
$Res call({
 LiftedWeight? weight, int? reps
});


@override $LiftedWeightCopyWith<$Res>? get weight;

}
/// @nodoc
class __$LoggedSetCopyWithImpl<$Res>
    implements _$LoggedSetCopyWith<$Res> {
  __$LoggedSetCopyWithImpl(this._self, this._then);

  final _LoggedSet _self;
  final $Res Function(_LoggedSet) _then;

/// Create a copy of LoggedSet
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? weight = freezed,Object? reps = freezed,}) {
  return _then(_LoggedSet(
weight: freezed == weight ? _self.weight : weight // ignore: cast_nullable_to_non_nullable
as LiftedWeight?,reps: freezed == reps ? _self.reps : reps // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

/// Create a copy of LoggedSet
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$LiftedWeightCopyWith<$Res>? get weight {
    if (_self.weight == null) {
    return null;
  }

  return $LiftedWeightCopyWith<$Res>(_self.weight!, (value) {
    return _then(_self.copyWith(weight: value));
  });
}
}

/// @nodoc
mixin _$SessionExercise {

/// The exercise as the plan had it when the session started.
 PlanExercise get planned;/// The sets done, in order. More than planned is fine.
 List<LoggedSet> get sets;
/// Create a copy of SessionExercise
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionExerciseCopyWith<SessionExercise> get copyWith => _$SessionExerciseCopyWithImpl<SessionExercise>(this as SessionExercise, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SessionExercise;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionExercise&&(identical(other.planned, _this.planned) || other.planned == _this.planned)&&const DeepCollectionEquality().equals(other.sets, _this.sets));
}


@override
int get hashCode {
  final _this = this as SessionExercise;
  return Object.hash(runtimeType,_this.planned,const DeepCollectionEquality().hash(_this.sets));
}

@override
String toString() {
  final _this = this as SessionExercise;
  return 'SessionExercise(planned: ${_this.planned}, sets: ${_this.sets})';
}


}

/// @nodoc
abstract mixin class $SessionExerciseCopyWith<$Res>  {
  factory $SessionExerciseCopyWith(SessionExercise value, $Res Function(SessionExercise) _then) = _$SessionExerciseCopyWithImpl;
@useResult
$Res call({
 PlanExercise planned, List<LoggedSet> sets
});


$PlanExerciseCopyWith<$Res> get planned;

}
/// @nodoc
class _$SessionExerciseCopyWithImpl<$Res>
    implements $SessionExerciseCopyWith<$Res> {
  _$SessionExerciseCopyWithImpl(this._self, this._then);

  final SessionExercise _self;
  final $Res Function(SessionExercise) _then;

/// Create a copy of SessionExercise
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? planned = null,Object? sets = null,}) {
  return _then(SessionExercise(
planned: null == planned ? _self.planned : planned // ignore: cast_nullable_to_non_nullable
as PlanExercise,sets: null == sets ? _self.sets : sets // ignore: cast_nullable_to_non_nullable
as List<LoggedSet>,
  ));
}
/// Create a copy of SessionExercise
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlanExerciseCopyWith<$Res> get planned {
  
  return $PlanExerciseCopyWith<$Res>(_self.planned, (value) {
    return _then(_self.copyWith(planned: value));
  });
}
}


/// Adds pattern-matching-related methods to [SessionExercise].
extension SessionExercisePatterns on SessionExercise {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SessionExercise value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SessionExercise() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SessionExercise value)  $default,){
final _that = this;
switch (_that) {
case _SessionExercise():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SessionExercise value)?  $default,){
final _that = this;
switch (_that) {
case _SessionExercise() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( PlanExercise planned,  List<LoggedSet> sets)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SessionExercise() when $default != null:
return $default(_that.planned,_that.sets);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( PlanExercise planned,  List<LoggedSet> sets)  $default,) {final _that = this;
switch (_that) {
case _SessionExercise():
return $default(_that.planned,_that.sets);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( PlanExercise planned,  List<LoggedSet> sets)?  $default,) {final _that = this;
switch (_that) {
case _SessionExercise() when $default != null:
return $default(_that.planned,_that.sets);case _:
  return null;

}
}

}

/// @nodoc


class _SessionExercise extends SessionExercise {
  const _SessionExercise({required this.planned,  List<LoggedSet> sets = const <LoggedSet>[]}): _sets = sets,super._();
  

/// The exercise as the plan had it when the session started.
@override final  PlanExercise planned;
/// The sets done, in order. More than planned is fine.
 final  List<LoggedSet> _sets;
/// The sets done, in order. More than planned is fine.
@override@JsonKey() List<LoggedSet> get sets {
  if (_sets is EqualUnmodifiableListView) return _sets;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sets);
}


/// Create a copy of SessionExercise
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionExerciseCopyWith<_SessionExercise> get copyWith => __$SessionExerciseCopyWithImpl<_SessionExercise>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionExercise&&(identical(other.planned, planned) || other.planned == planned)&&const DeepCollectionEquality().equals(other.sets, _sets));
}


@override
int get hashCode {
    return Object.hash(runtimeType,planned,const DeepCollectionEquality().hash(_sets));
}

@override
String toString() {
    return 'SessionExercise(planned: $planned, sets: $sets)';
}


}

/// @nodoc
abstract mixin class _$SessionExerciseCopyWith<$Res> implements $SessionExerciseCopyWith<$Res> {
  factory _$SessionExerciseCopyWith(_SessionExercise value, $Res Function(_SessionExercise) _then) = __$SessionExerciseCopyWithImpl;
@override @useResult
$Res call({
 PlanExercise planned, List<LoggedSet> sets
});


@override $PlanExerciseCopyWith<$Res> get planned;

}
/// @nodoc
class __$SessionExerciseCopyWithImpl<$Res>
    implements _$SessionExerciseCopyWith<$Res> {
  __$SessionExerciseCopyWithImpl(this._self, this._then);

  final _SessionExercise _self;
  final $Res Function(_SessionExercise) _then;

/// Create a copy of SessionExercise
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? planned = null,Object? sets = null,}) {
  return _then(_SessionExercise(
planned: null == planned ? _self.planned : planned // ignore: cast_nullable_to_non_nullable
as PlanExercise,sets: null == sets ? _self._sets : sets // ignore: cast_nullable_to_non_nullable
as List<LoggedSet>,
  ));
}

/// Create a copy of SessionExercise
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlanExerciseCopyWith<$Res> get planned {
  
  return $PlanExerciseCopyWith<$Res>(_self.planned, (value) {
    return _then(_self.copyWith(planned: value));
  });
}
}

/// @nodoc
mixin _$WorkoutSession {

/// Stable for its life ([newWorkoutSessionId]).
 String get id;/// The day it's for, at local midnight.
 DateTime get date;/// The `PlanItem.id` it counts toward. Kept after that item leaves the
/// plan; it then counts under "Other" (`workoutWeek`).
 String get planItemId;/// The [PlanWorkout.id] it was started from.
 String get workoutId;/// What the workout was called.
 String get name;/// When it was started.
 DateTime get startedAt;/// When it was finished, or `null` while it's underway.
 DateTime? get finishedAt;/// The workout's type, as Apple Health's code, if it had one.
 String? get activityType;/// What it trained.
 List<WorkoutFocus> get focuses;/// The workout's note.
 String? get note;/// Times round, for a circuit.
 int? get rounds;/// The exercises, in the plan's order, with what was done.
 List<SessionExercise> get exercises;
/// Create a copy of WorkoutSession
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkoutSessionCopyWith<WorkoutSession> get copyWith => _$WorkoutSessionCopyWithImpl<WorkoutSession>(this as WorkoutSession, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WorkoutSession;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkoutSession&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.date, _this.date) || other.date == _this.date)&&(identical(other.planItemId, _this.planItemId) || other.planItemId == _this.planItemId)&&(identical(other.workoutId, _this.workoutId) || other.workoutId == _this.workoutId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.startedAt, _this.startedAt) || other.startedAt == _this.startedAt)&&(identical(other.finishedAt, _this.finishedAt) || other.finishedAt == _this.finishedAt)&&(identical(other.activityType, _this.activityType) || other.activityType == _this.activityType)&&const DeepCollectionEquality().equals(other.focuses, _this.focuses)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.rounds, _this.rounds) || other.rounds == _this.rounds)&&const DeepCollectionEquality().equals(other.exercises, _this.exercises));
}


@override
int get hashCode {
  final _this = this as WorkoutSession;
  return Object.hash(runtimeType,_this.id,_this.date,_this.planItemId,_this.workoutId,_this.name,_this.startedAt,_this.finishedAt,_this.activityType,const DeepCollectionEquality().hash(_this.focuses),_this.note,_this.rounds,const DeepCollectionEquality().hash(_this.exercises));
}

@override
String toString() {
  final _this = this as WorkoutSession;
  return 'WorkoutSession(id: ${_this.id}, date: ${_this.date}, planItemId: ${_this.planItemId}, workoutId: ${_this.workoutId}, name: ${_this.name}, startedAt: ${_this.startedAt}, finishedAt: ${_this.finishedAt}, activityType: ${_this.activityType}, focuses: ${_this.focuses}, note: ${_this.note}, rounds: ${_this.rounds}, exercises: ${_this.exercises})';
}


}

/// @nodoc
abstract mixin class $WorkoutSessionCopyWith<$Res>  {
  factory $WorkoutSessionCopyWith(WorkoutSession value, $Res Function(WorkoutSession) _then) = _$WorkoutSessionCopyWithImpl;
@useResult
$Res call({
 String id, DateTime date, String planItemId, String workoutId, String name, DateTime startedAt, DateTime? finishedAt, String? activityType, List<WorkoutFocus> focuses, String? note, int? rounds, List<SessionExercise> exercises
});




}
/// @nodoc
class _$WorkoutSessionCopyWithImpl<$Res>
    implements $WorkoutSessionCopyWith<$Res> {
  _$WorkoutSessionCopyWithImpl(this._self, this._then);

  final WorkoutSession _self;
  final $Res Function(WorkoutSession) _then;

/// Create a copy of WorkoutSession
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? date = null,Object? planItemId = null,Object? workoutId = null,Object? name = null,Object? startedAt = null,Object? finishedAt = freezed,Object? activityType = freezed,Object? focuses = null,Object? note = freezed,Object? rounds = freezed,Object? exercises = null,}) {
  return _then(WorkoutSession(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,planItemId: null == planItemId ? _self.planItemId : planItemId // ignore: cast_nullable_to_non_nullable
as String,workoutId: null == workoutId ? _self.workoutId : workoutId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,finishedAt: freezed == finishedAt ? _self.finishedAt : finishedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,activityType: freezed == activityType ? _self.activityType : activityType // ignore: cast_nullable_to_non_nullable
as String?,focuses: null == focuses ? _self.focuses : focuses // ignore: cast_nullable_to_non_nullable
as List<WorkoutFocus>,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,rounds: freezed == rounds ? _self.rounds : rounds // ignore: cast_nullable_to_non_nullable
as int?,exercises: null == exercises ? _self.exercises : exercises // ignore: cast_nullable_to_non_nullable
as List<SessionExercise>,
  ));
}

}


/// Adds pattern-matching-related methods to [WorkoutSession].
extension WorkoutSessionPatterns on WorkoutSession {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WorkoutSession value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WorkoutSession() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WorkoutSession value)  $default,){
final _that = this;
switch (_that) {
case _WorkoutSession():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WorkoutSession value)?  $default,){
final _that = this;
switch (_that) {
case _WorkoutSession() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  DateTime date,  String planItemId,  String workoutId,  String name,  DateTime startedAt,  DateTime? finishedAt,  String? activityType,  List<WorkoutFocus> focuses,  String? note,  int? rounds,  List<SessionExercise> exercises)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WorkoutSession() when $default != null:
return $default(_that.id,_that.date,_that.planItemId,_that.workoutId,_that.name,_that.startedAt,_that.finishedAt,_that.activityType,_that.focuses,_that.note,_that.rounds,_that.exercises);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  DateTime date,  String planItemId,  String workoutId,  String name,  DateTime startedAt,  DateTime? finishedAt,  String? activityType,  List<WorkoutFocus> focuses,  String? note,  int? rounds,  List<SessionExercise> exercises)  $default,) {final _that = this;
switch (_that) {
case _WorkoutSession():
return $default(_that.id,_that.date,_that.planItemId,_that.workoutId,_that.name,_that.startedAt,_that.finishedAt,_that.activityType,_that.focuses,_that.note,_that.rounds,_that.exercises);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  DateTime date,  String planItemId,  String workoutId,  String name,  DateTime startedAt,  DateTime? finishedAt,  String? activityType,  List<WorkoutFocus> focuses,  String? note,  int? rounds,  List<SessionExercise> exercises)?  $default,) {final _that = this;
switch (_that) {
case _WorkoutSession() when $default != null:
return $default(_that.id,_that.date,_that.planItemId,_that.workoutId,_that.name,_that.startedAt,_that.finishedAt,_that.activityType,_that.focuses,_that.note,_that.rounds,_that.exercises);case _:
  return null;

}
}

}

/// @nodoc


class _WorkoutSession extends WorkoutSession {
  const _WorkoutSession({required this.id, required this.date, required this.planItemId, required this.workoutId, required this.name, required this.startedAt, this.finishedAt, this.activityType,  List<WorkoutFocus> focuses = const <WorkoutFocus>[], this.note, this.rounds,  List<SessionExercise> exercises = const <SessionExercise>[]}): _focuses = focuses,_exercises = exercises,super._();
  

/// Stable for its life ([newWorkoutSessionId]).
@override final  String id;
/// The day it's for, at local midnight.
@override final  DateTime date;
/// The `PlanItem.id` it counts toward. Kept after that item leaves the
/// plan; it then counts under "Other" (`workoutWeek`).
@override final  String planItemId;
/// The [PlanWorkout.id] it was started from.
@override final  String workoutId;
/// What the workout was called.
@override final  String name;
/// When it was started.
@override final  DateTime startedAt;
/// When it was finished, or `null` while it's underway.
@override final  DateTime? finishedAt;
/// The workout's type, as Apple Health's code, if it had one.
@override final  String? activityType;
/// What it trained.
 final  List<WorkoutFocus> _focuses;
/// What it trained.
@override@JsonKey() List<WorkoutFocus> get focuses {
  if (_focuses is EqualUnmodifiableListView) return _focuses;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_focuses);
}

/// The workout's note.
@override final  String? note;
/// Times round, for a circuit.
@override final  int? rounds;
/// The exercises, in the plan's order, with what was done.
 final  List<SessionExercise> _exercises;
/// The exercises, in the plan's order, with what was done.
@override@JsonKey() List<SessionExercise> get exercises {
  if (_exercises is EqualUnmodifiableListView) return _exercises;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_exercises);
}


/// Create a copy of WorkoutSession
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WorkoutSessionCopyWith<_WorkoutSession> get copyWith => __$WorkoutSessionCopyWithImpl<_WorkoutSession>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkoutSession&&(identical(other.id, id) || other.id == id)&&(identical(other.date, date) || other.date == date)&&(identical(other.planItemId, planItemId) || other.planItemId == planItemId)&&(identical(other.workoutId, workoutId) || other.workoutId == workoutId)&&(identical(other.name, name) || other.name == name)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.finishedAt, finishedAt) || other.finishedAt == finishedAt)&&(identical(other.activityType, activityType) || other.activityType == activityType)&&const DeepCollectionEquality().equals(other.focuses, _focuses)&&(identical(other.note, note) || other.note == note)&&(identical(other.rounds, rounds) || other.rounds == rounds)&&const DeepCollectionEquality().equals(other.exercises, _exercises));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,date,planItemId,workoutId,name,startedAt,finishedAt,activityType,const DeepCollectionEquality().hash(_focuses),note,rounds,const DeepCollectionEquality().hash(_exercises));
}

@override
String toString() {
    return 'WorkoutSession(id: $id, date: $date, planItemId: $planItemId, workoutId: $workoutId, name: $name, startedAt: $startedAt, finishedAt: $finishedAt, activityType: $activityType, focuses: $focuses, note: $note, rounds: $rounds, exercises: $exercises)';
}


}

/// @nodoc
abstract mixin class _$WorkoutSessionCopyWith<$Res> implements $WorkoutSessionCopyWith<$Res> {
  factory _$WorkoutSessionCopyWith(_WorkoutSession value, $Res Function(_WorkoutSession) _then) = __$WorkoutSessionCopyWithImpl;
@override @useResult
$Res call({
 String id, DateTime date, String planItemId, String workoutId, String name, DateTime startedAt, DateTime? finishedAt, String? activityType, List<WorkoutFocus> focuses, String? note, int? rounds, List<SessionExercise> exercises
});




}
/// @nodoc
class __$WorkoutSessionCopyWithImpl<$Res>
    implements _$WorkoutSessionCopyWith<$Res> {
  __$WorkoutSessionCopyWithImpl(this._self, this._then);

  final _WorkoutSession _self;
  final $Res Function(_WorkoutSession) _then;

/// Create a copy of WorkoutSession
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? date = null,Object? planItemId = null,Object? workoutId = null,Object? name = null,Object? startedAt = null,Object? finishedAt = freezed,Object? activityType = freezed,Object? focuses = null,Object? note = freezed,Object? rounds = freezed,Object? exercises = null,}) {
  return _then(_WorkoutSession(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,planItemId: null == planItemId ? _self.planItemId : planItemId // ignore: cast_nullable_to_non_nullable
as String,workoutId: null == workoutId ? _self.workoutId : workoutId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,finishedAt: freezed == finishedAt ? _self.finishedAt : finishedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,activityType: freezed == activityType ? _self.activityType : activityType // ignore: cast_nullable_to_non_nullable
as String?,focuses: null == focuses ? _self._focuses : focuses // ignore: cast_nullable_to_non_nullable
as List<WorkoutFocus>,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,rounds: freezed == rounds ? _self.rounds : rounds // ignore: cast_nullable_to_non_nullable
as int?,exercises: null == exercises ? _self._exercises : exercises // ignore: cast_nullable_to_non_nullable
as List<SessionExercise>,
  ));
}


}

// dart format on
