// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'workout_answer.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$WorkoutAnswer {

/// The day it was for, at local midnight.
 DateTime get date;/// The `PlanItem.id` the person said yes to.
 String get planItemId;/// When the person answered.
 DateTime get answeredAt;
/// Create a copy of WorkoutAnswer
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkoutAnswerCopyWith<WorkoutAnswer> get copyWith => _$WorkoutAnswerCopyWithImpl<WorkoutAnswer>(this as WorkoutAnswer, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WorkoutAnswer;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkoutAnswer&&(identical(other.date, _this.date) || other.date == _this.date)&&(identical(other.planItemId, _this.planItemId) || other.planItemId == _this.planItemId)&&(identical(other.answeredAt, _this.answeredAt) || other.answeredAt == _this.answeredAt));
}


@override
int get hashCode {
  final _this = this as WorkoutAnswer;
  return Object.hash(runtimeType,_this.date,_this.planItemId,_this.answeredAt);
}

@override
String toString() {
  final _this = this as WorkoutAnswer;
  return 'WorkoutAnswer(date: ${_this.date}, planItemId: ${_this.planItemId}, answeredAt: ${_this.answeredAt})';
}


}

/// @nodoc
abstract mixin class $WorkoutAnswerCopyWith<$Res>  {
  factory $WorkoutAnswerCopyWith(WorkoutAnswer value, $Res Function(WorkoutAnswer) _then) = _$WorkoutAnswerCopyWithImpl;
@useResult
$Res call({
 DateTime date, String planItemId, DateTime answeredAt
});




}
/// @nodoc
class _$WorkoutAnswerCopyWithImpl<$Res>
    implements $WorkoutAnswerCopyWith<$Res> {
  _$WorkoutAnswerCopyWithImpl(this._self, this._then);

  final WorkoutAnswer _self;
  final $Res Function(WorkoutAnswer) _then;

/// Create a copy of WorkoutAnswer
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? date = null,Object? planItemId = null,Object? answeredAt = null,}) {
  return _then(WorkoutAnswer(
date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,planItemId: null == planItemId ? _self.planItemId : planItemId // ignore: cast_nullable_to_non_nullable
as String,answeredAt: null == answeredAt ? _self.answeredAt : answeredAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [WorkoutAnswer].
extension WorkoutAnswerPatterns on WorkoutAnswer {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WorkoutAnswer value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WorkoutAnswer() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WorkoutAnswer value)  $default,){
final _that = this;
switch (_that) {
case _WorkoutAnswer():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WorkoutAnswer value)?  $default,){
final _that = this;
switch (_that) {
case _WorkoutAnswer() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime date,  String planItemId,  DateTime answeredAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WorkoutAnswer() when $default != null:
return $default(_that.date,_that.planItemId,_that.answeredAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime date,  String planItemId,  DateTime answeredAt)  $default,) {final _that = this;
switch (_that) {
case _WorkoutAnswer():
return $default(_that.date,_that.planItemId,_that.answeredAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime date,  String planItemId,  DateTime answeredAt)?  $default,) {final _that = this;
switch (_that) {
case _WorkoutAnswer() when $default != null:
return $default(_that.date,_that.planItemId,_that.answeredAt);case _:
  return null;

}
}

}

/// @nodoc


class _WorkoutAnswer extends WorkoutAnswer {
  const _WorkoutAnswer({required this.date, required this.planItemId, required this.answeredAt}): super._();
  

/// The day it was for, at local midnight.
@override final  DateTime date;
/// The `PlanItem.id` the person said yes to.
@override final  String planItemId;
/// When the person answered.
@override final  DateTime answeredAt;

/// Create a copy of WorkoutAnswer
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WorkoutAnswerCopyWith<_WorkoutAnswer> get copyWith => __$WorkoutAnswerCopyWithImpl<_WorkoutAnswer>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkoutAnswer&&(identical(other.date, date) || other.date == date)&&(identical(other.planItemId, planItemId) || other.planItemId == planItemId)&&(identical(other.answeredAt, answeredAt) || other.answeredAt == answeredAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,date,planItemId,answeredAt);
}

@override
String toString() {
    return 'WorkoutAnswer(date: $date, planItemId: $planItemId, answeredAt: $answeredAt)';
}


}

/// @nodoc
abstract mixin class _$WorkoutAnswerCopyWith<$Res> implements $WorkoutAnswerCopyWith<$Res> {
  factory _$WorkoutAnswerCopyWith(_WorkoutAnswer value, $Res Function(_WorkoutAnswer) _then) = __$WorkoutAnswerCopyWithImpl;
@override @useResult
$Res call({
 DateTime date, String planItemId, DateTime answeredAt
});




}
/// @nodoc
class __$WorkoutAnswerCopyWithImpl<$Res>
    implements _$WorkoutAnswerCopyWith<$Res> {
  __$WorkoutAnswerCopyWithImpl(this._self, this._then);

  final _WorkoutAnswer _self;
  final $Res Function(_WorkoutAnswer) _then;

/// Create a copy of WorkoutAnswer
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? date = null,Object? planItemId = null,Object? answeredAt = null,}) {
  return _then(_WorkoutAnswer(
date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,planItemId: null == planItemId ? _self.planItemId : planItemId // ignore: cast_nullable_to_non_nullable
as String,answeredAt: null == answeredAt ? _self.answeredAt : answeredAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
