// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'workouts_data.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$WorkoutsData {

 WorkoutPlan get plan;/// Health workout type code to a plan item's id, or `null` for "not in
/// the plan". A type with **no entry** is unlinked: the person hasn't
/// chosen yet, so it's asked once.
 Map<String, String?> get links;/// The person's "yes" answers, oldest first.
 List<WorkoutAnswer> get answers;/// Workouts logged by hand (#340), oldest day first.
 List<LoggedWorkout> get logged;/// Workouts from the plan that were started (#558), oldest first, an
/// unfinished one included.
 List<WorkoutSession> get sessions;
/// Create a copy of WorkoutsData
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkoutsDataCopyWith<WorkoutsData> get copyWith => _$WorkoutsDataCopyWithImpl<WorkoutsData>(this as WorkoutsData, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WorkoutsData;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkoutsData&&(identical(other.plan, _this.plan) || other.plan == _this.plan)&&const DeepCollectionEquality().equals(other.links, _this.links)&&const DeepCollectionEquality().equals(other.answers, _this.answers)&&const DeepCollectionEquality().equals(other.logged, _this.logged)&&const DeepCollectionEquality().equals(other.sessions, _this.sessions));
}


@override
int get hashCode {
  final _this = this as WorkoutsData;
  return Object.hash(runtimeType,_this.plan,const DeepCollectionEquality().hash(_this.links),const DeepCollectionEquality().hash(_this.answers),const DeepCollectionEquality().hash(_this.logged),const DeepCollectionEquality().hash(_this.sessions));
}

@override
String toString() {
  final _this = this as WorkoutsData;
  return 'WorkoutsData(plan: ${_this.plan}, links: ${_this.links}, answers: ${_this.answers}, logged: ${_this.logged}, sessions: ${_this.sessions})';
}


}

/// @nodoc
abstract mixin class $WorkoutsDataCopyWith<$Res>  {
  factory $WorkoutsDataCopyWith(WorkoutsData value, $Res Function(WorkoutsData) _then) = _$WorkoutsDataCopyWithImpl;
@useResult
$Res call({
 WorkoutPlan plan, Map<String, String?> links, List<WorkoutAnswer> answers, List<LoggedWorkout> logged, List<WorkoutSession> sessions
});


$WorkoutPlanCopyWith<$Res> get plan;

}
/// @nodoc
class _$WorkoutsDataCopyWithImpl<$Res>
    implements $WorkoutsDataCopyWith<$Res> {
  _$WorkoutsDataCopyWithImpl(this._self, this._then);

  final WorkoutsData _self;
  final $Res Function(WorkoutsData) _then;

/// Create a copy of WorkoutsData
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? plan = null,Object? links = null,Object? answers = null,Object? logged = null,Object? sessions = null,}) {
  return _then(WorkoutsData(
plan: null == plan ? _self.plan : plan // ignore: cast_nullable_to_non_nullable
as WorkoutPlan,links: null == links ? _self.links : links // ignore: cast_nullable_to_non_nullable
as Map<String, String?>,answers: null == answers ? _self.answers : answers // ignore: cast_nullable_to_non_nullable
as List<WorkoutAnswer>,logged: null == logged ? _self.logged : logged // ignore: cast_nullable_to_non_nullable
as List<LoggedWorkout>,sessions: null == sessions ? _self.sessions : sessions // ignore: cast_nullable_to_non_nullable
as List<WorkoutSession>,
  ));
}
/// Create a copy of WorkoutsData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WorkoutPlanCopyWith<$Res> get plan {
  
  return $WorkoutPlanCopyWith<$Res>(_self.plan, (value) {
    return _then(_self.copyWith(plan: value));
  });
}
}


/// Adds pattern-matching-related methods to [WorkoutsData].
extension WorkoutsDataPatterns on WorkoutsData {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WorkoutsData value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WorkoutsData() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WorkoutsData value)  $default,){
final _that = this;
switch (_that) {
case _WorkoutsData():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WorkoutsData value)?  $default,){
final _that = this;
switch (_that) {
case _WorkoutsData() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( WorkoutPlan plan,  Map<String, String?> links,  List<WorkoutAnswer> answers,  List<LoggedWorkout> logged,  List<WorkoutSession> sessions)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WorkoutsData() when $default != null:
return $default(_that.plan,_that.links,_that.answers,_that.logged,_that.sessions);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( WorkoutPlan plan,  Map<String, String?> links,  List<WorkoutAnswer> answers,  List<LoggedWorkout> logged,  List<WorkoutSession> sessions)  $default,) {final _that = this;
switch (_that) {
case _WorkoutsData():
return $default(_that.plan,_that.links,_that.answers,_that.logged,_that.sessions);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( WorkoutPlan plan,  Map<String, String?> links,  List<WorkoutAnswer> answers,  List<LoggedWorkout> logged,  List<WorkoutSession> sessions)?  $default,) {final _that = this;
switch (_that) {
case _WorkoutsData() when $default != null:
return $default(_that.plan,_that.links,_that.answers,_that.logged,_that.sessions);case _:
  return null;

}
}

}

/// @nodoc


class _WorkoutsData extends WorkoutsData {
  const _WorkoutsData({this.plan = WorkoutPlan.empty,  Map<String, String?> links = const <String, String?>{},  List<WorkoutAnswer> answers = const <WorkoutAnswer>[],  List<LoggedWorkout> logged = const <LoggedWorkout>[],  List<WorkoutSession> sessions = const <WorkoutSession>[]}): _links = links,_answers = answers,_logged = logged,_sessions = sessions,super._();
  

@override@JsonKey() final  WorkoutPlan plan;
/// Health workout type code to a plan item's id, or `null` for "not in
/// the plan". A type with **no entry** is unlinked: the person hasn't
/// chosen yet, so it's asked once.
 final  Map<String, String?> _links;
/// Health workout type code to a plan item's id, or `null` for "not in
/// the plan". A type with **no entry** is unlinked: the person hasn't
/// chosen yet, so it's asked once.
@override@JsonKey() Map<String, String?> get links {
  if (_links is EqualUnmodifiableMapView) return _links;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_links);
}

/// The person's "yes" answers, oldest first.
 final  List<WorkoutAnswer> _answers;
/// The person's "yes" answers, oldest first.
@override@JsonKey() List<WorkoutAnswer> get answers {
  if (_answers is EqualUnmodifiableListView) return _answers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_answers);
}

/// Workouts logged by hand (#340), oldest day first.
 final  List<LoggedWorkout> _logged;
/// Workouts logged by hand (#340), oldest day first.
@override@JsonKey() List<LoggedWorkout> get logged {
  if (_logged is EqualUnmodifiableListView) return _logged;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_logged);
}

/// Workouts from the plan that were started (#558), oldest first, an
/// unfinished one included.
 final  List<WorkoutSession> _sessions;
/// Workouts from the plan that were started (#558), oldest first, an
/// unfinished one included.
@override@JsonKey() List<WorkoutSession> get sessions {
  if (_sessions is EqualUnmodifiableListView) return _sessions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sessions);
}


/// Create a copy of WorkoutsData
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WorkoutsDataCopyWith<_WorkoutsData> get copyWith => __$WorkoutsDataCopyWithImpl<_WorkoutsData>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkoutsData&&(identical(other.plan, plan) || other.plan == plan)&&const DeepCollectionEquality().equals(other.links, _links)&&const DeepCollectionEquality().equals(other.answers, _answers)&&const DeepCollectionEquality().equals(other.logged, _logged)&&const DeepCollectionEquality().equals(other.sessions, _sessions));
}


@override
int get hashCode {
    return Object.hash(runtimeType,plan,const DeepCollectionEquality().hash(_links),const DeepCollectionEquality().hash(_answers),const DeepCollectionEquality().hash(_logged),const DeepCollectionEquality().hash(_sessions));
}

@override
String toString() {
    return 'WorkoutsData(plan: $plan, links: $links, answers: $answers, logged: $logged, sessions: $sessions)';
}


}

/// @nodoc
abstract mixin class _$WorkoutsDataCopyWith<$Res> implements $WorkoutsDataCopyWith<$Res> {
  factory _$WorkoutsDataCopyWith(_WorkoutsData value, $Res Function(_WorkoutsData) _then) = __$WorkoutsDataCopyWithImpl;
@override @useResult
$Res call({
 WorkoutPlan plan, Map<String, String?> links, List<WorkoutAnswer> answers, List<LoggedWorkout> logged, List<WorkoutSession> sessions
});


@override $WorkoutPlanCopyWith<$Res> get plan;

}
/// @nodoc
class __$WorkoutsDataCopyWithImpl<$Res>
    implements _$WorkoutsDataCopyWith<$Res> {
  __$WorkoutsDataCopyWithImpl(this._self, this._then);

  final _WorkoutsData _self;
  final $Res Function(_WorkoutsData) _then;

/// Create a copy of WorkoutsData
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? plan = null,Object? links = null,Object? answers = null,Object? logged = null,Object? sessions = null,}) {
  return _then(_WorkoutsData(
plan: null == plan ? _self.plan : plan // ignore: cast_nullable_to_non_nullable
as WorkoutPlan,links: null == links ? _self._links : links // ignore: cast_nullable_to_non_nullable
as Map<String, String?>,answers: null == answers ? _self._answers : answers // ignore: cast_nullable_to_non_nullable
as List<WorkoutAnswer>,logged: null == logged ? _self._logged : logged // ignore: cast_nullable_to_non_nullable
as List<LoggedWorkout>,sessions: null == sessions ? _self._sessions : sessions // ignore: cast_nullable_to_non_nullable
as List<WorkoutSession>,
  ));
}

/// Create a copy of WorkoutsData
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$WorkoutPlanCopyWith<$Res> get plan {
  
  return $WorkoutPlanCopyWith<$Res>(_self.plan, (value) {
    return _then(_self.copyWith(plan: value));
  });
}
}

// dart format on
