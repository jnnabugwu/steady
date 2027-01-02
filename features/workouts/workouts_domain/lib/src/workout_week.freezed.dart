// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'workout_week.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PlanItemWeek {

 PlanItem get item;/// Workouts Health recorded this week that count toward the item
/// (their type is linked to it), oldest first.
 List<HealthWorkout> get recorded;/// The person's own "yes" answers this week, oldest day first. Shown
/// apart from [recorded]. A day Health recorded this item on, or the
/// person logged it or did it from the plan on, has no "yes" here: that workout stands, so one
/// day isn't counted twice.
 List<WorkoutAnswer> get saidYes;/// Workouts logged by hand toward the item this week (#340), oldest day
/// first. Each counts, two on one day included.
 List<LoggedWorkout> get logged;/// Finished workouts from the plan toward the item this week (#558) that
/// Health has no workout for, oldest first: the person's word, like
/// [logged]. One Health did record is in [recorded] instead, and in
/// [WorkoutWeek.recordedSessions].
 List<WorkoutSession> get sessions;
/// Create a copy of PlanItemWeek
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlanItemWeekCopyWith<PlanItemWeek> get copyWith => _$PlanItemWeekCopyWithImpl<PlanItemWeek>(this as PlanItemWeek, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PlanItemWeek;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlanItemWeek&&(identical(other.item, _this.item) || other.item == _this.item)&&const DeepCollectionEquality().equals(other.recorded, _this.recorded)&&const DeepCollectionEquality().equals(other.saidYes, _this.saidYes)&&const DeepCollectionEquality().equals(other.logged, _this.logged)&&const DeepCollectionEquality().equals(other.sessions, _this.sessions));
}


@override
int get hashCode {
  final _this = this as PlanItemWeek;
  return Object.hash(runtimeType,_this.item,const DeepCollectionEquality().hash(_this.recorded),const DeepCollectionEquality().hash(_this.saidYes),const DeepCollectionEquality().hash(_this.logged),const DeepCollectionEquality().hash(_this.sessions));
}

@override
String toString() {
  final _this = this as PlanItemWeek;
  return 'PlanItemWeek(item: ${_this.item}, recorded: ${_this.recorded}, saidYes: ${_this.saidYes}, logged: ${_this.logged}, sessions: ${_this.sessions})';
}


}

/// @nodoc
abstract mixin class $PlanItemWeekCopyWith<$Res>  {
  factory $PlanItemWeekCopyWith(PlanItemWeek value, $Res Function(PlanItemWeek) _then) = _$PlanItemWeekCopyWithImpl;
@useResult
$Res call({
 PlanItem item, List<HealthWorkout> recorded, List<WorkoutAnswer> saidYes, List<LoggedWorkout> logged, List<WorkoutSession> sessions
});


$PlanItemCopyWith<$Res> get item;

}
/// @nodoc
class _$PlanItemWeekCopyWithImpl<$Res>
    implements $PlanItemWeekCopyWith<$Res> {
  _$PlanItemWeekCopyWithImpl(this._self, this._then);

  final PlanItemWeek _self;
  final $Res Function(PlanItemWeek) _then;

/// Create a copy of PlanItemWeek
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? item = null,Object? recorded = null,Object? saidYes = null,Object? logged = null,Object? sessions = null,}) {
  return _then(PlanItemWeek(
item: null == item ? _self.item : item // ignore: cast_nullable_to_non_nullable
as PlanItem,recorded: null == recorded ? _self.recorded : recorded // ignore: cast_nullable_to_non_nullable
as List<HealthWorkout>,saidYes: null == saidYes ? _self.saidYes : saidYes // ignore: cast_nullable_to_non_nullable
as List<WorkoutAnswer>,logged: null == logged ? _self.logged : logged // ignore: cast_nullable_to_non_nullable
as List<LoggedWorkout>,sessions: null == sessions ? _self.sessions : sessions // ignore: cast_nullable_to_non_nullable
as List<WorkoutSession>,
  ));
}
/// Create a copy of PlanItemWeek
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlanItemCopyWith<$Res> get item {
  
  return $PlanItemCopyWith<$Res>(_self.item, (value) {
    return _then(_self.copyWith(item: value));
  });
}
}


/// Adds pattern-matching-related methods to [PlanItemWeek].
extension PlanItemWeekPatterns on PlanItemWeek {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlanItemWeek value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlanItemWeek() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlanItemWeek value)  $default,){
final _that = this;
switch (_that) {
case _PlanItemWeek():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlanItemWeek value)?  $default,){
final _that = this;
switch (_that) {
case _PlanItemWeek() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( PlanItem item,  List<HealthWorkout> recorded,  List<WorkoutAnswer> saidYes,  List<LoggedWorkout> logged,  List<WorkoutSession> sessions)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlanItemWeek() when $default != null:
return $default(_that.item,_that.recorded,_that.saidYes,_that.logged,_that.sessions);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( PlanItem item,  List<HealthWorkout> recorded,  List<WorkoutAnswer> saidYes,  List<LoggedWorkout> logged,  List<WorkoutSession> sessions)  $default,) {final _that = this;
switch (_that) {
case _PlanItemWeek():
return $default(_that.item,_that.recorded,_that.saidYes,_that.logged,_that.sessions);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( PlanItem item,  List<HealthWorkout> recorded,  List<WorkoutAnswer> saidYes,  List<LoggedWorkout> logged,  List<WorkoutSession> sessions)?  $default,) {final _that = this;
switch (_that) {
case _PlanItemWeek() when $default != null:
return $default(_that.item,_that.recorded,_that.saidYes,_that.logged,_that.sessions);case _:
  return null;

}
}

}

/// @nodoc


class _PlanItemWeek extends PlanItemWeek {
  const _PlanItemWeek({required this.item, required  List<HealthWorkout> recorded, required  List<WorkoutAnswer> saidYes,  List<LoggedWorkout> logged = const <LoggedWorkout>[],  List<WorkoutSession> sessions = const <WorkoutSession>[]}): _recorded = recorded,_saidYes = saidYes,_logged = logged,_sessions = sessions,super._();
  

@override final  PlanItem item;
/// Workouts Health recorded this week that count toward the item
/// (their type is linked to it), oldest first.
 final  List<HealthWorkout> _recorded;
/// Workouts Health recorded this week that count toward the item
/// (their type is linked to it), oldest first.
@override List<HealthWorkout> get recorded {
  if (_recorded is EqualUnmodifiableListView) return _recorded;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_recorded);
}

/// The person's own "yes" answers this week, oldest day first. Shown
/// apart from [recorded]. A day Health recorded this item on, or the
/// person logged it or did it from the plan on, has no "yes" here: that workout stands, so one
/// day isn't counted twice.
 final  List<WorkoutAnswer> _saidYes;
/// The person's own "yes" answers this week, oldest day first. Shown
/// apart from [recorded]. A day Health recorded this item on, or the
/// person logged it or did it from the plan on, has no "yes" here: that workout stands, so one
/// day isn't counted twice.
@override List<WorkoutAnswer> get saidYes {
  if (_saidYes is EqualUnmodifiableListView) return _saidYes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_saidYes);
}

/// Workouts logged by hand toward the item this week (#340), oldest day
/// first. Each counts, two on one day included.
 final  List<LoggedWorkout> _logged;
/// Workouts logged by hand toward the item this week (#340), oldest day
/// first. Each counts, two on one day included.
@override@JsonKey() List<LoggedWorkout> get logged {
  if (_logged is EqualUnmodifiableListView) return _logged;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_logged);
}

/// Finished workouts from the plan toward the item this week (#558) that
/// Health has no workout for, oldest first: the person's word, like
/// [logged]. One Health did record is in [recorded] instead, and in
/// [WorkoutWeek.recordedSessions].
 final  List<WorkoutSession> _sessions;
/// Finished workouts from the plan toward the item this week (#558) that
/// Health has no workout for, oldest first: the person's word, like
/// [logged]. One Health did record is in [recorded] instead, and in
/// [WorkoutWeek.recordedSessions].
@override@JsonKey() List<WorkoutSession> get sessions {
  if (_sessions is EqualUnmodifiableListView) return _sessions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sessions);
}


/// Create a copy of PlanItemWeek
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlanItemWeekCopyWith<_PlanItemWeek> get copyWith => __$PlanItemWeekCopyWithImpl<_PlanItemWeek>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlanItemWeek&&(identical(other.item, item) || other.item == item)&&const DeepCollectionEquality().equals(other.recorded, _recorded)&&const DeepCollectionEquality().equals(other.saidYes, _saidYes)&&const DeepCollectionEquality().equals(other.logged, _logged)&&const DeepCollectionEquality().equals(other.sessions, _sessions));
}


@override
int get hashCode {
    return Object.hash(runtimeType,item,const DeepCollectionEquality().hash(_recorded),const DeepCollectionEquality().hash(_saidYes),const DeepCollectionEquality().hash(_logged),const DeepCollectionEquality().hash(_sessions));
}

@override
String toString() {
    return 'PlanItemWeek(item: $item, recorded: $recorded, saidYes: $saidYes, logged: $logged, sessions: $sessions)';
}


}

/// @nodoc
abstract mixin class _$PlanItemWeekCopyWith<$Res> implements $PlanItemWeekCopyWith<$Res> {
  factory _$PlanItemWeekCopyWith(_PlanItemWeek value, $Res Function(_PlanItemWeek) _then) = __$PlanItemWeekCopyWithImpl;
@override @useResult
$Res call({
 PlanItem item, List<HealthWorkout> recorded, List<WorkoutAnswer> saidYes, List<LoggedWorkout> logged, List<WorkoutSession> sessions
});


@override $PlanItemCopyWith<$Res> get item;

}
/// @nodoc
class __$PlanItemWeekCopyWithImpl<$Res>
    implements _$PlanItemWeekCopyWith<$Res> {
  __$PlanItemWeekCopyWithImpl(this._self, this._then);

  final _PlanItemWeek _self;
  final $Res Function(_PlanItemWeek) _then;

/// Create a copy of PlanItemWeek
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? item = null,Object? recorded = null,Object? saidYes = null,Object? logged = null,Object? sessions = null,}) {
  return _then(_PlanItemWeek(
item: null == item ? _self.item : item // ignore: cast_nullable_to_non_nullable
as PlanItem,recorded: null == recorded ? _self._recorded : recorded // ignore: cast_nullable_to_non_nullable
as List<HealthWorkout>,saidYes: null == saidYes ? _self._saidYes : saidYes // ignore: cast_nullable_to_non_nullable
as List<WorkoutAnswer>,logged: null == logged ? _self._logged : logged // ignore: cast_nullable_to_non_nullable
as List<LoggedWorkout>,sessions: null == sessions ? _self._sessions : sessions // ignore: cast_nullable_to_non_nullable
as List<WorkoutSession>,
  ));
}

/// Create a copy of PlanItemWeek
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlanItemCopyWith<$Res> get item {
  
  return $PlanItemCopyWith<$Res>(_self.item, (value) {
    return _then(_self.copyWith(item: value));
  });
}
}

/// @nodoc
mixin _$WorkoutWeek {

 WorkoutWindow get window;/// One entry per plan item, in plan order.
 List<PlanItemWeek> get items;/// Recorded workouts the person linked to "not in the plan" (or whose
/// item is gone from the plan), oldest first. The week view's "Other".
 List<HealthWorkout> get other;/// Recorded workouts of a type the person hasn't chosen for yet, oldest
/// first. They count toward nothing until chosen.
 List<HealthWorkout> get unlinked;/// Workouts logged by hand this week that count toward no plan item
/// (none picked, or theirs left the plan), oldest day first. Shown under
/// "Other" with [other].
 List<LoggedWorkout> get otherLogged;/// Finished workouts from the plan whose item has since left it, and
/// that Health has no workout for, oldest first. Under "Other" too.
 List<WorkoutSession> get otherSessions;/// This week's finished sessions that Health recorded too, oldest first,
/// each with its workout. They're counted there, not here.
 List<RecordedSession> get recordedSessions;
/// Create a copy of WorkoutWeek
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkoutWeekCopyWith<WorkoutWeek> get copyWith => _$WorkoutWeekCopyWithImpl<WorkoutWeek>(this as WorkoutWeek, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WorkoutWeek;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkoutWeek&&(identical(other.window, _this.window) || other.window == _this.window)&&const DeepCollectionEquality().equals(other.items, _this.items)&&const DeepCollectionEquality().equals(other.other, _this.other)&&const DeepCollectionEquality().equals(other.unlinked, _this.unlinked)&&const DeepCollectionEquality().equals(other.otherLogged, _this.otherLogged)&&const DeepCollectionEquality().equals(other.otherSessions, _this.otherSessions)&&const DeepCollectionEquality().equals(other.recordedSessions, _this.recordedSessions));
}


@override
int get hashCode {
  final _this = this as WorkoutWeek;
  return Object.hash(runtimeType,_this.window,const DeepCollectionEquality().hash(_this.items),const DeepCollectionEquality().hash(_this.other),const DeepCollectionEquality().hash(_this.unlinked),const DeepCollectionEquality().hash(_this.otherLogged),const DeepCollectionEquality().hash(_this.otherSessions),const DeepCollectionEquality().hash(_this.recordedSessions));
}

@override
String toString() {
  final _this = this as WorkoutWeek;
  return 'WorkoutWeek(window: ${_this.window}, items: ${_this.items}, other: ${_this.other}, unlinked: ${_this.unlinked}, otherLogged: ${_this.otherLogged}, otherSessions: ${_this.otherSessions}, recordedSessions: ${_this.recordedSessions})';
}


}

/// @nodoc
abstract mixin class $WorkoutWeekCopyWith<$Res>  {
  factory $WorkoutWeekCopyWith(WorkoutWeek value, $Res Function(WorkoutWeek) _then) = _$WorkoutWeekCopyWithImpl;
@useResult
$Res call({
 WorkoutWindow window, List<PlanItemWeek> items, List<HealthWorkout> other, List<HealthWorkout> unlinked, List<LoggedWorkout> otherLogged, List<WorkoutSession> otherSessions, List<RecordedSession> recordedSessions
});




}
/// @nodoc
class _$WorkoutWeekCopyWithImpl<$Res>
    implements $WorkoutWeekCopyWith<$Res> {
  _$WorkoutWeekCopyWithImpl(this._self, this._then);

  final WorkoutWeek _self;
  final $Res Function(WorkoutWeek) _then;

/// Create a copy of WorkoutWeek
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? window = null,Object? items = null,Object? other = null,Object? unlinked = null,Object? otherLogged = null,Object? otherSessions = null,Object? recordedSessions = null,}) {
  return _then(WorkoutWeek(
window: null == window ? _self.window : window // ignore: cast_nullable_to_non_nullable
as WorkoutWindow,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<PlanItemWeek>,other: null == other ? _self.other : other // ignore: cast_nullable_to_non_nullable
as List<HealthWorkout>,unlinked: null == unlinked ? _self.unlinked : unlinked // ignore: cast_nullable_to_non_nullable
as List<HealthWorkout>,otherLogged: null == otherLogged ? _self.otherLogged : otherLogged // ignore: cast_nullable_to_non_nullable
as List<LoggedWorkout>,otherSessions: null == otherSessions ? _self.otherSessions : otherSessions // ignore: cast_nullable_to_non_nullable
as List<WorkoutSession>,recordedSessions: null == recordedSessions ? _self.recordedSessions : recordedSessions // ignore: cast_nullable_to_non_nullable
as List<RecordedSession>,
  ));
}

}


/// Adds pattern-matching-related methods to [WorkoutWeek].
extension WorkoutWeekPatterns on WorkoutWeek {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WorkoutWeek value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WorkoutWeek() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WorkoutWeek value)  $default,){
final _that = this;
switch (_that) {
case _WorkoutWeek():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WorkoutWeek value)?  $default,){
final _that = this;
switch (_that) {
case _WorkoutWeek() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( WorkoutWindow window,  List<PlanItemWeek> items,  List<HealthWorkout> other,  List<HealthWorkout> unlinked,  List<LoggedWorkout> otherLogged,  List<WorkoutSession> otherSessions,  List<RecordedSession> recordedSessions)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WorkoutWeek() when $default != null:
return $default(_that.window,_that.items,_that.other,_that.unlinked,_that.otherLogged,_that.otherSessions,_that.recordedSessions);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( WorkoutWindow window,  List<PlanItemWeek> items,  List<HealthWorkout> other,  List<HealthWorkout> unlinked,  List<LoggedWorkout> otherLogged,  List<WorkoutSession> otherSessions,  List<RecordedSession> recordedSessions)  $default,) {final _that = this;
switch (_that) {
case _WorkoutWeek():
return $default(_that.window,_that.items,_that.other,_that.unlinked,_that.otherLogged,_that.otherSessions,_that.recordedSessions);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( WorkoutWindow window,  List<PlanItemWeek> items,  List<HealthWorkout> other,  List<HealthWorkout> unlinked,  List<LoggedWorkout> otherLogged,  List<WorkoutSession> otherSessions,  List<RecordedSession> recordedSessions)?  $default,) {final _that = this;
switch (_that) {
case _WorkoutWeek() when $default != null:
return $default(_that.window,_that.items,_that.other,_that.unlinked,_that.otherLogged,_that.otherSessions,_that.recordedSessions);case _:
  return null;

}
}

}

/// @nodoc


class _WorkoutWeek extends WorkoutWeek {
  const _WorkoutWeek({required this.window, required  List<PlanItemWeek> items, required  List<HealthWorkout> other, required  List<HealthWorkout> unlinked,  List<LoggedWorkout> otherLogged = const <LoggedWorkout>[],  List<WorkoutSession> otherSessions = const <WorkoutSession>[],  List<RecordedSession> recordedSessions = const <RecordedSession>[]}): _items = items,_other = other,_unlinked = unlinked,_otherLogged = otherLogged,_otherSessions = otherSessions,_recordedSessions = recordedSessions,super._();
  

@override final  WorkoutWindow window;
/// One entry per plan item, in plan order.
 final  List<PlanItemWeek> _items;
/// One entry per plan item, in plan order.
@override List<PlanItemWeek> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

/// Recorded workouts the person linked to "not in the plan" (or whose
/// item is gone from the plan), oldest first. The week view's "Other".
 final  List<HealthWorkout> _other;
/// Recorded workouts the person linked to "not in the plan" (or whose
/// item is gone from the plan), oldest first. The week view's "Other".
@override List<HealthWorkout> get other {
  if (_other is EqualUnmodifiableListView) return _other;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_other);
}

/// Recorded workouts of a type the person hasn't chosen for yet, oldest
/// first. They count toward nothing until chosen.
 final  List<HealthWorkout> _unlinked;
/// Recorded workouts of a type the person hasn't chosen for yet, oldest
/// first. They count toward nothing until chosen.
@override List<HealthWorkout> get unlinked {
  if (_unlinked is EqualUnmodifiableListView) return _unlinked;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_unlinked);
}

/// Workouts logged by hand this week that count toward no plan item
/// (none picked, or theirs left the plan), oldest day first. Shown under
/// "Other" with [other].
 final  List<LoggedWorkout> _otherLogged;
/// Workouts logged by hand this week that count toward no plan item
/// (none picked, or theirs left the plan), oldest day first. Shown under
/// "Other" with [other].
@override@JsonKey() List<LoggedWorkout> get otherLogged {
  if (_otherLogged is EqualUnmodifiableListView) return _otherLogged;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_otherLogged);
}

/// Finished workouts from the plan whose item has since left it, and
/// that Health has no workout for, oldest first. Under "Other" too.
 final  List<WorkoutSession> _otherSessions;
/// Finished workouts from the plan whose item has since left it, and
/// that Health has no workout for, oldest first. Under "Other" too.
@override@JsonKey() List<WorkoutSession> get otherSessions {
  if (_otherSessions is EqualUnmodifiableListView) return _otherSessions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_otherSessions);
}

/// This week's finished sessions that Health recorded too, oldest first,
/// each with its workout. They're counted there, not here.
 final  List<RecordedSession> _recordedSessions;
/// This week's finished sessions that Health recorded too, oldest first,
/// each with its workout. They're counted there, not here.
@override@JsonKey() List<RecordedSession> get recordedSessions {
  if (_recordedSessions is EqualUnmodifiableListView) return _recordedSessions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_recordedSessions);
}


/// Create a copy of WorkoutWeek
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WorkoutWeekCopyWith<_WorkoutWeek> get copyWith => __$WorkoutWeekCopyWithImpl<_WorkoutWeek>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkoutWeek&&(identical(other.window, window) || other.window == window)&&const DeepCollectionEquality().equals(other.items, _items)&&const DeepCollectionEquality().equals(other.other, this._other)&&const DeepCollectionEquality().equals(other.unlinked, _unlinked)&&const DeepCollectionEquality().equals(other.otherLogged, _otherLogged)&&const DeepCollectionEquality().equals(other.otherSessions, _otherSessions)&&const DeepCollectionEquality().equals(other.recordedSessions, _recordedSessions));
}


@override
int get hashCode {
    return Object.hash(runtimeType,window,const DeepCollectionEquality().hash(_items),const DeepCollectionEquality().hash(_other),const DeepCollectionEquality().hash(_unlinked),const DeepCollectionEquality().hash(_otherLogged),const DeepCollectionEquality().hash(_otherSessions),const DeepCollectionEquality().hash(_recordedSessions));
}

@override
String toString() {
    return 'WorkoutWeek(window: $window, items: $items, other: $other, unlinked: $unlinked, otherLogged: $otherLogged, otherSessions: $otherSessions, recordedSessions: $recordedSessions)';
}


}

/// @nodoc
abstract mixin class _$WorkoutWeekCopyWith<$Res> implements $WorkoutWeekCopyWith<$Res> {
  factory _$WorkoutWeekCopyWith(_WorkoutWeek value, $Res Function(_WorkoutWeek) _then) = __$WorkoutWeekCopyWithImpl;
@override @useResult
$Res call({
 WorkoutWindow window, List<PlanItemWeek> items, List<HealthWorkout> other, List<HealthWorkout> unlinked, List<LoggedWorkout> otherLogged, List<WorkoutSession> otherSessions, List<RecordedSession> recordedSessions
});




}
/// @nodoc
class __$WorkoutWeekCopyWithImpl<$Res>
    implements _$WorkoutWeekCopyWith<$Res> {
  __$WorkoutWeekCopyWithImpl(this._self, this._then);

  final _WorkoutWeek _self;
  final $Res Function(_WorkoutWeek) _then;

/// Create a copy of WorkoutWeek
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? window = null,Object? items = null,Object? other = null,Object? unlinked = null,Object? otherLogged = null,Object? otherSessions = null,Object? recordedSessions = null,}) {
  return _then(_WorkoutWeek(
window: null == window ? _self.window : window // ignore: cast_nullable_to_non_nullable
as WorkoutWindow,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<PlanItemWeek>,other: null == other ? _self._other : other // ignore: cast_nullable_to_non_nullable
as List<HealthWorkout>,unlinked: null == unlinked ? _self._unlinked : unlinked // ignore: cast_nullable_to_non_nullable
as List<HealthWorkout>,otherLogged: null == otherLogged ? _self._otherLogged : otherLogged // ignore: cast_nullable_to_non_nullable
as List<LoggedWorkout>,otherSessions: null == otherSessions ? _self._otherSessions : otherSessions // ignore: cast_nullable_to_non_nullable
as List<WorkoutSession>,recordedSessions: null == recordedSessions ? _self._recordedSessions : recordedSessions // ignore: cast_nullable_to_non_nullable
as List<RecordedSession>,
  ));
}


}

// dart format on
