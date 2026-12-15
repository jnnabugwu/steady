// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'workout_reminder_answer.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$WorkoutReminderAnswer {

 DateTime get date; List<String> get planItemIds; DateTime get answeredAt;
/// Create a copy of WorkoutReminderAnswer
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkoutReminderAnswerCopyWith<WorkoutReminderAnswer> get copyWith => _$WorkoutReminderAnswerCopyWithImpl<WorkoutReminderAnswer>(this as WorkoutReminderAnswer, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WorkoutReminderAnswer;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkoutReminderAnswer&&(identical(other.date, _this.date) || other.date == _this.date)&&const DeepCollectionEquality().equals(other.planItemIds, _this.planItemIds)&&(identical(other.answeredAt, _this.answeredAt) || other.answeredAt == _this.answeredAt));
}


@override
int get hashCode {
  final _this = this as WorkoutReminderAnswer;
  return Object.hash(runtimeType,_this.date,const DeepCollectionEquality().hash(_this.planItemIds),_this.answeredAt);
}

@override
String toString() {
  final _this = this as WorkoutReminderAnswer;
  return 'WorkoutReminderAnswer(date: ${_this.date}, planItemIds: ${_this.planItemIds}, answeredAt: ${_this.answeredAt})';
}


}

/// @nodoc
abstract mixin class $WorkoutReminderAnswerCopyWith<$Res>  {
  factory $WorkoutReminderAnswerCopyWith(WorkoutReminderAnswer value, $Res Function(WorkoutReminderAnswer) _then) = _$WorkoutReminderAnswerCopyWithImpl;
@useResult
$Res call({
 DateTime date, List<String> planItemIds, DateTime answeredAt
});




}
/// @nodoc
class _$WorkoutReminderAnswerCopyWithImpl<$Res>
    implements $WorkoutReminderAnswerCopyWith<$Res> {
  _$WorkoutReminderAnswerCopyWithImpl(this._self, this._then);

  final WorkoutReminderAnswer _self;
  final $Res Function(WorkoutReminderAnswer) _then;

/// Create a copy of WorkoutReminderAnswer
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? date = null,Object? planItemIds = null,Object? answeredAt = null,}) {
  return _then(WorkoutReminderAnswer(
date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,planItemIds: null == planItemIds ? _self.planItemIds : planItemIds // ignore: cast_nullable_to_non_nullable
as List<String>,answeredAt: null == answeredAt ? _self.answeredAt : answeredAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [WorkoutReminderAnswer].
extension WorkoutReminderAnswerPatterns on WorkoutReminderAnswer {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WorkoutReminderAnswer value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WorkoutReminderAnswer() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WorkoutReminderAnswer value)  $default,){
final _that = this;
switch (_that) {
case _WorkoutReminderAnswer():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WorkoutReminderAnswer value)?  $default,){
final _that = this;
switch (_that) {
case _WorkoutReminderAnswer() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime date,  List<String> planItemIds,  DateTime answeredAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WorkoutReminderAnswer() when $default != null:
return $default(_that.date,_that.planItemIds,_that.answeredAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime date,  List<String> planItemIds,  DateTime answeredAt)  $default,) {final _that = this;
switch (_that) {
case _WorkoutReminderAnswer():
return $default(_that.date,_that.planItemIds,_that.answeredAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime date,  List<String> planItemIds,  DateTime answeredAt)?  $default,) {final _that = this;
switch (_that) {
case _WorkoutReminderAnswer() when $default != null:
return $default(_that.date,_that.planItemIds,_that.answeredAt);case _:
  return null;

}
}

}

/// @nodoc


class _WorkoutReminderAnswer extends WorkoutReminderAnswer {
  const _WorkoutReminderAnswer({required this.date, required  List<String> planItemIds, required this.answeredAt}): _planItemIds = planItemIds,super._();
  

@override final  DateTime date;
 final  List<String> _planItemIds;
@override List<String> get planItemIds {
  if (_planItemIds is EqualUnmodifiableListView) return _planItemIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_planItemIds);
}

@override final  DateTime answeredAt;

/// Create a copy of WorkoutReminderAnswer
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WorkoutReminderAnswerCopyWith<_WorkoutReminderAnswer> get copyWith => __$WorkoutReminderAnswerCopyWithImpl<_WorkoutReminderAnswer>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkoutReminderAnswer&&(identical(other.date, date) || other.date == date)&&const DeepCollectionEquality().equals(other.planItemIds, _planItemIds)&&(identical(other.answeredAt, answeredAt) || other.answeredAt == answeredAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,date,const DeepCollectionEquality().hash(_planItemIds),answeredAt);
}

@override
String toString() {
    return 'WorkoutReminderAnswer(date: $date, planItemIds: $planItemIds, answeredAt: $answeredAt)';
}


}

/// @nodoc
abstract mixin class _$WorkoutReminderAnswerCopyWith<$Res> implements $WorkoutReminderAnswerCopyWith<$Res> {
  factory _$WorkoutReminderAnswerCopyWith(_WorkoutReminderAnswer value, $Res Function(_WorkoutReminderAnswer) _then) = __$WorkoutReminderAnswerCopyWithImpl;
@override @useResult
$Res call({
 DateTime date, List<String> planItemIds, DateTime answeredAt
});




}
/// @nodoc
class __$WorkoutReminderAnswerCopyWithImpl<$Res>
    implements _$WorkoutReminderAnswerCopyWith<$Res> {
  __$WorkoutReminderAnswerCopyWithImpl(this._self, this._then);

  final _WorkoutReminderAnswer _self;
  final $Res Function(_WorkoutReminderAnswer) _then;

/// Create a copy of WorkoutReminderAnswer
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? date = null,Object? planItemIds = null,Object? answeredAt = null,}) {
  return _then(_WorkoutReminderAnswer(
date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,planItemIds: null == planItemIds ? _self._planItemIds : planItemIds // ignore: cast_nullable_to_non_nullable
as List<String>,answeredAt: null == answeredAt ? _self.answeredAt : answeredAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
