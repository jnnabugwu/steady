// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'reminder_answer.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ReminderAnswer {

 DateTime get date; ReminderChoice get choice; DateTime get answeredAt;
/// Create a copy of ReminderAnswer
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReminderAnswerCopyWith<ReminderAnswer> get copyWith => _$ReminderAnswerCopyWithImpl<ReminderAnswer>(this as ReminderAnswer, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ReminderAnswer;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReminderAnswer&&(identical(other.date, _this.date) || other.date == _this.date)&&(identical(other.choice, _this.choice) || other.choice == _this.choice)&&(identical(other.answeredAt, _this.answeredAt) || other.answeredAt == _this.answeredAt));
}


@override
int get hashCode {
  final _this = this as ReminderAnswer;
  return Object.hash(runtimeType,_this.date,_this.choice,_this.answeredAt);
}

@override
String toString() {
  final _this = this as ReminderAnswer;
  return 'ReminderAnswer(date: ${_this.date}, choice: ${_this.choice}, answeredAt: ${_this.answeredAt})';
}


}

/// @nodoc
abstract mixin class $ReminderAnswerCopyWith<$Res>  {
  factory $ReminderAnswerCopyWith(ReminderAnswer value, $Res Function(ReminderAnswer) _then) = _$ReminderAnswerCopyWithImpl;
@useResult
$Res call({
 DateTime date, ReminderChoice choice, DateTime answeredAt
});




}
/// @nodoc
class _$ReminderAnswerCopyWithImpl<$Res>
    implements $ReminderAnswerCopyWith<$Res> {
  _$ReminderAnswerCopyWithImpl(this._self, this._then);

  final ReminderAnswer _self;
  final $Res Function(ReminderAnswer) _then;

/// Create a copy of ReminderAnswer
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? date = null,Object? choice = null,Object? answeredAt = null,}) {
  return _then(ReminderAnswer(
date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,choice: null == choice ? _self.choice : choice // ignore: cast_nullable_to_non_nullable
as ReminderChoice,answeredAt: null == answeredAt ? _self.answeredAt : answeredAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [ReminderAnswer].
extension ReminderAnswerPatterns on ReminderAnswer {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReminderAnswer value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReminderAnswer() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReminderAnswer value)  $default,){
final _that = this;
switch (_that) {
case _ReminderAnswer():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReminderAnswer value)?  $default,){
final _that = this;
switch (_that) {
case _ReminderAnswer() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime date,  ReminderChoice choice,  DateTime answeredAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReminderAnswer() when $default != null:
return $default(_that.date,_that.choice,_that.answeredAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime date,  ReminderChoice choice,  DateTime answeredAt)  $default,) {final _that = this;
switch (_that) {
case _ReminderAnswer():
return $default(_that.date,_that.choice,_that.answeredAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime date,  ReminderChoice choice,  DateTime answeredAt)?  $default,) {final _that = this;
switch (_that) {
case _ReminderAnswer() when $default != null:
return $default(_that.date,_that.choice,_that.answeredAt);case _:
  return null;

}
}

}

/// @nodoc


class _ReminderAnswer extends ReminderAnswer {
  const _ReminderAnswer({required this.date, required this.choice, required this.answeredAt}): super._();
  

@override final  DateTime date;
@override final  ReminderChoice choice;
@override final  DateTime answeredAt;

/// Create a copy of ReminderAnswer
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReminderAnswerCopyWith<_ReminderAnswer> get copyWith => __$ReminderAnswerCopyWithImpl<_ReminderAnswer>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReminderAnswer&&(identical(other.date, date) || other.date == date)&&(identical(other.choice, choice) || other.choice == choice)&&(identical(other.answeredAt, answeredAt) || other.answeredAt == answeredAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,date,choice,answeredAt);
}

@override
String toString() {
    return 'ReminderAnswer(date: $date, choice: $choice, answeredAt: $answeredAt)';
}


}

/// @nodoc
abstract mixin class _$ReminderAnswerCopyWith<$Res> implements $ReminderAnswerCopyWith<$Res> {
  factory _$ReminderAnswerCopyWith(_ReminderAnswer value, $Res Function(_ReminderAnswer) _then) = __$ReminderAnswerCopyWithImpl;
@override @useResult
$Res call({
 DateTime date, ReminderChoice choice, DateTime answeredAt
});




}
/// @nodoc
class __$ReminderAnswerCopyWithImpl<$Res>
    implements _$ReminderAnswerCopyWith<$Res> {
  __$ReminderAnswerCopyWithImpl(this._self, this._then);

  final _ReminderAnswer _self;
  final $Res Function(_ReminderAnswer) _then;

/// Create a copy of ReminderAnswer
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? date = null,Object? choice = null,Object? answeredAt = null,}) {
  return _then(_ReminderAnswer(
date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,choice: null == choice ? _self.choice : choice // ignore: cast_nullable_to_non_nullable
as ReminderChoice,answeredAt: null == answeredAt ? _self.answeredAt : answeredAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
