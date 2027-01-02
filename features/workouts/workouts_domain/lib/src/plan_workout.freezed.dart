// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'plan_workout.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$WorkoutFocus {

 String get name;
/// Create a copy of WorkoutFocus
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkoutFocusCopyWith<WorkoutFocus> get copyWith => _$WorkoutFocusCopyWithImpl<WorkoutFocus>(this as WorkoutFocus, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WorkoutFocus;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkoutFocus&&(identical(other.name, _this.name) || other.name == _this.name));
}


@override
int get hashCode {
  final _this = this as WorkoutFocus;
  return Object.hash(runtimeType,_this.name);
}

@override
String toString() {
  final _this = this as WorkoutFocus;
  return 'WorkoutFocus(name: ${_this.name})';
}


}

/// @nodoc
abstract mixin class $WorkoutFocusCopyWith<$Res>  {
  factory $WorkoutFocusCopyWith(WorkoutFocus value, $Res Function(WorkoutFocus) _then) = _$WorkoutFocusCopyWithImpl;
@useResult
$Res call({
 String name
});




}
/// @nodoc
class _$WorkoutFocusCopyWithImpl<$Res>
    implements $WorkoutFocusCopyWith<$Res> {
  _$WorkoutFocusCopyWithImpl(this._self, this._then);

  final WorkoutFocus _self;
  final $Res Function(WorkoutFocus) _then;

/// Create a copy of WorkoutFocus
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,}) {
  return _then(WorkoutFocus(
null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [WorkoutFocus].
extension WorkoutFocusPatterns on WorkoutFocus {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WorkoutFocus value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WorkoutFocus() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WorkoutFocus value)  $default,){
final _that = this;
switch (_that) {
case _WorkoutFocus():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WorkoutFocus value)?  $default,){
final _that = this;
switch (_that) {
case _WorkoutFocus() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WorkoutFocus() when $default != null:
return $default(_that.name);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name)  $default,) {final _that = this;
switch (_that) {
case _WorkoutFocus():
return $default(_that.name);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name)?  $default,) {final _that = this;
switch (_that) {
case _WorkoutFocus() when $default != null:
return $default(_that.name);case _:
  return null;

}
}

}

/// @nodoc


class _WorkoutFocus extends WorkoutFocus {
  const _WorkoutFocus(this.name): super._();
  

@override final  String name;

/// Create a copy of WorkoutFocus
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WorkoutFocusCopyWith<_WorkoutFocus> get copyWith => __$WorkoutFocusCopyWithImpl<_WorkoutFocus>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkoutFocus&&(identical(other.name, name) || other.name == name));
}


@override
int get hashCode {
    return Object.hash(runtimeType,name);
}

@override
String toString() {
    return 'WorkoutFocus(name: $name)';
}


}

/// @nodoc
abstract mixin class _$WorkoutFocusCopyWith<$Res> implements $WorkoutFocusCopyWith<$Res> {
  factory _$WorkoutFocusCopyWith(_WorkoutFocus value, $Res Function(_WorkoutFocus) _then) = __$WorkoutFocusCopyWithImpl;
@override @useResult
$Res call({
 String name
});




}
/// @nodoc
class __$WorkoutFocusCopyWithImpl<$Res>
    implements _$WorkoutFocusCopyWith<$Res> {
  __$WorkoutFocusCopyWithImpl(this._self, this._then);

  final _WorkoutFocus _self;
  final $Res Function(_WorkoutFocus) _then;

/// Create a copy of WorkoutFocus
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,}) {
  return _then(_WorkoutFocus(
null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
mixin _$PlannedReps {

/// The plan's own words, never rewritten.
 String get text;/// How many reps, to fill in when a set is logged: 12 for "12–15" (the
/// low end), 8 for "8 each". `null` for a time, a distance or anything
/// else with no number of reps ("45 sec", "Down & back", "To failure").
 int? get count;
/// Create a copy of PlannedReps
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlannedRepsCopyWith<PlannedReps> get copyWith => _$PlannedRepsCopyWithImpl<PlannedReps>(this as PlannedReps, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PlannedReps;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlannedReps&&(identical(other.text, _this.text) || other.text == _this.text)&&(identical(other.count, _this.count) || other.count == _this.count));
}


@override
int get hashCode {
  final _this = this as PlannedReps;
  return Object.hash(runtimeType,_this.text,_this.count);
}

@override
String toString() {
  final _this = this as PlannedReps;
  return 'PlannedReps(text: ${_this.text}, count: ${_this.count})';
}


}

/// @nodoc
abstract mixin class $PlannedRepsCopyWith<$Res>  {
  factory $PlannedRepsCopyWith(PlannedReps value, $Res Function(PlannedReps) _then) = _$PlannedRepsCopyWithImpl;
@useResult
$Res call({
 String text, int? count
});




}
/// @nodoc
class _$PlannedRepsCopyWithImpl<$Res>
    implements $PlannedRepsCopyWith<$Res> {
  _$PlannedRepsCopyWithImpl(this._self, this._then);

  final PlannedReps _self;
  final $Res Function(PlannedReps) _then;

/// Create a copy of PlannedReps
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? text = null,Object? count = freezed,}) {
  return _then(PlannedReps(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,count: freezed == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [PlannedReps].
extension PlannedRepsPatterns on PlannedReps {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlannedReps value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlannedReps() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlannedReps value)  $default,){
final _that = this;
switch (_that) {
case _PlannedReps():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlannedReps value)?  $default,){
final _that = this;
switch (_that) {
case _PlannedReps() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String text,  int? count)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlannedReps() when $default != null:
return $default(_that.text,_that.count);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String text,  int? count)  $default,) {final _that = this;
switch (_that) {
case _PlannedReps():
return $default(_that.text,_that.count);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String text,  int? count)?  $default,) {final _that = this;
switch (_that) {
case _PlannedReps() when $default != null:
return $default(_that.text,_that.count);case _:
  return null;

}
}

}

/// @nodoc


class _PlannedReps extends PlannedReps {
  const _PlannedReps({required this.text, this.count}): super._();
  

/// The plan's own words, never rewritten.
@override final  String text;
/// How many reps, to fill in when a set is logged: 12 for "12–15" (the
/// low end), 8 for "8 each". `null` for a time, a distance or anything
/// else with no number of reps ("45 sec", "Down & back", "To failure").
@override final  int? count;

/// Create a copy of PlannedReps
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlannedRepsCopyWith<_PlannedReps> get copyWith => __$PlannedRepsCopyWithImpl<_PlannedReps>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlannedReps&&(identical(other.text, text) || other.text == text)&&(identical(other.count, count) || other.count == count));
}


@override
int get hashCode {
    return Object.hash(runtimeType,text,count);
}

@override
String toString() {
    return 'PlannedReps(text: $text, count: $count)';
}


}

/// @nodoc
abstract mixin class _$PlannedRepsCopyWith<$Res> implements $PlannedRepsCopyWith<$Res> {
  factory _$PlannedRepsCopyWith(_PlannedReps value, $Res Function(_PlannedReps) _then) = __$PlannedRepsCopyWithImpl;
@override @useResult
$Res call({
 String text, int? count
});




}
/// @nodoc
class __$PlannedRepsCopyWithImpl<$Res>
    implements _$PlannedRepsCopyWith<$Res> {
  __$PlannedRepsCopyWithImpl(this._self, this._then);

  final _PlannedReps _self;
  final $Res Function(_PlannedReps) _then;

/// Create a copy of PlannedReps
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? text = null,Object? count = freezed,}) {
  return _then(_PlannedReps(
text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,count: freezed == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

/// @nodoc
mixin _$PlanExercise {

/// Stable for its life ([newPlanExerciseId]).
 String get id;/// What the plan calls it.
 String get name;/// How many reps, as the plan wrote them.
 PlannedReps get reps;/// How many sets, 1 to [planMaxSets]. In a circuit, sets in each round.
 int get sets;/// The plan's note for it ("Slow on the way down").
 String? get note;
/// Create a copy of PlanExercise
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlanExerciseCopyWith<PlanExercise> get copyWith => _$PlanExerciseCopyWithImpl<PlanExercise>(this as PlanExercise, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PlanExercise;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlanExercise&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.reps, _this.reps) || other.reps == _this.reps)&&(identical(other.sets, _this.sets) || other.sets == _this.sets)&&(identical(other.note, _this.note) || other.note == _this.note));
}


@override
int get hashCode {
  final _this = this as PlanExercise;
  return Object.hash(runtimeType,_this.id,_this.name,_this.reps,_this.sets,_this.note);
}

@override
String toString() {
  final _this = this as PlanExercise;
  return 'PlanExercise(id: ${_this.id}, name: ${_this.name}, reps: ${_this.reps}, sets: ${_this.sets}, note: ${_this.note})';
}


}

/// @nodoc
abstract mixin class $PlanExerciseCopyWith<$Res>  {
  factory $PlanExerciseCopyWith(PlanExercise value, $Res Function(PlanExercise) _then) = _$PlanExerciseCopyWithImpl;
@useResult
$Res call({
 String id, String name, PlannedReps reps, int sets, String? note
});


$PlannedRepsCopyWith<$Res> get reps;

}
/// @nodoc
class _$PlanExerciseCopyWithImpl<$Res>
    implements $PlanExerciseCopyWith<$Res> {
  _$PlanExerciseCopyWithImpl(this._self, this._then);

  final PlanExercise _self;
  final $Res Function(PlanExercise) _then;

/// Create a copy of PlanExercise
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? reps = null,Object? sets = null,Object? note = freezed,}) {
  return _then(PlanExercise(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,reps: null == reps ? _self.reps : reps // ignore: cast_nullable_to_non_nullable
as PlannedReps,sets: null == sets ? _self.sets : sets // ignore: cast_nullable_to_non_nullable
as int,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of PlanExercise
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlannedRepsCopyWith<$Res> get reps {
  
  return $PlannedRepsCopyWith<$Res>(_self.reps, (value) {
    return _then(_self.copyWith(reps: value));
  });
}
}


/// Adds pattern-matching-related methods to [PlanExercise].
extension PlanExercisePatterns on PlanExercise {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlanExercise value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlanExercise() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlanExercise value)  $default,){
final _that = this;
switch (_that) {
case _PlanExercise():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlanExercise value)?  $default,){
final _that = this;
switch (_that) {
case _PlanExercise() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  PlannedReps reps,  int sets,  String? note)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlanExercise() when $default != null:
return $default(_that.id,_that.name,_that.reps,_that.sets,_that.note);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  PlannedReps reps,  int sets,  String? note)  $default,) {final _that = this;
switch (_that) {
case _PlanExercise():
return $default(_that.id,_that.name,_that.reps,_that.sets,_that.note);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  PlannedReps reps,  int sets,  String? note)?  $default,) {final _that = this;
switch (_that) {
case _PlanExercise() when $default != null:
return $default(_that.id,_that.name,_that.reps,_that.sets,_that.note);case _:
  return null;

}
}

}

/// @nodoc


class _PlanExercise extends PlanExercise {
  const _PlanExercise({required this.id, required this.name, required this.reps, this.sets = 1, this.note}): super._();
  

/// Stable for its life ([newPlanExerciseId]).
@override final  String id;
/// What the plan calls it.
@override final  String name;
/// How many reps, as the plan wrote them.
@override final  PlannedReps reps;
/// How many sets, 1 to [planMaxSets]. In a circuit, sets in each round.
@override@JsonKey() final  int sets;
/// The plan's note for it ("Slow on the way down").
@override final  String? note;

/// Create a copy of PlanExercise
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlanExerciseCopyWith<_PlanExercise> get copyWith => __$PlanExerciseCopyWithImpl<_PlanExercise>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlanExercise&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.reps, reps) || other.reps == reps)&&(identical(other.sets, sets) || other.sets == sets)&&(identical(other.note, note) || other.note == note));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,reps,sets,note);
}

@override
String toString() {
    return 'PlanExercise(id: $id, name: $name, reps: $reps, sets: $sets, note: $note)';
}


}

/// @nodoc
abstract mixin class _$PlanExerciseCopyWith<$Res> implements $PlanExerciseCopyWith<$Res> {
  factory _$PlanExerciseCopyWith(_PlanExercise value, $Res Function(_PlanExercise) _then) = __$PlanExerciseCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, PlannedReps reps, int sets, String? note
});


@override $PlannedRepsCopyWith<$Res> get reps;

}
/// @nodoc
class __$PlanExerciseCopyWithImpl<$Res>
    implements _$PlanExerciseCopyWith<$Res> {
  __$PlanExerciseCopyWithImpl(this._self, this._then);

  final _PlanExercise _self;
  final $Res Function(_PlanExercise) _then;

/// Create a copy of PlanExercise
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? reps = null,Object? sets = null,Object? note = freezed,}) {
  return _then(_PlanExercise(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,reps: null == reps ? _self.reps : reps // ignore: cast_nullable_to_non_nullable
as PlannedReps,sets: null == sets ? _self.sets : sets // ignore: cast_nullable_to_non_nullable
as int,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of PlanExercise
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlannedRepsCopyWith<$Res> get reps {
  
  return $PlannedRepsCopyWith<$Res>(_self.reps, (value) {
    return _then(_self.copyWith(reps: value));
  });
}
}

/// @nodoc
mixin _$PlanWorkout {

/// Stable for its life ([newPlanWorkoutId]): sessions point at it.
 String get id;/// What the plan calls it.
 String get name;/// The day it's planned for, `DateTime.monday`..`sunday` (1 to 7), or
/// `null` for no fixed day.
 int? get weekday;/// Its workout type, as Apple Health's code (`workoutTypeName`), or
/// `null` when it has none. It doesn't decide what the workout counts
/// toward: its plan item does.
 String? get activityType;/// What it trains, in order, without duplicates ([withFocus]).
 List<WorkoutFocus> get focuses;/// The plan's own note ("Skip if you swim that day").
 String? get note;/// How many times round, for a circuit, 1 to [planMaxSets]. `null`: not
/// a circuit.
 int? get rounds;/// The exercises, in the plan's order.
 List<PlanExercise> get exercises;
/// Create a copy of PlanWorkout
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlanWorkoutCopyWith<PlanWorkout> get copyWith => _$PlanWorkoutCopyWithImpl<PlanWorkout>(this as PlanWorkout, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PlanWorkout;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlanWorkout&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.weekday, _this.weekday) || other.weekday == _this.weekday)&&(identical(other.activityType, _this.activityType) || other.activityType == _this.activityType)&&const DeepCollectionEquality().equals(other.focuses, _this.focuses)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.rounds, _this.rounds) || other.rounds == _this.rounds)&&const DeepCollectionEquality().equals(other.exercises, _this.exercises));
}


@override
int get hashCode {
  final _this = this as PlanWorkout;
  return Object.hash(runtimeType,_this.id,_this.name,_this.weekday,_this.activityType,const DeepCollectionEquality().hash(_this.focuses),_this.note,_this.rounds,const DeepCollectionEquality().hash(_this.exercises));
}

@override
String toString() {
  final _this = this as PlanWorkout;
  return 'PlanWorkout(id: ${_this.id}, name: ${_this.name}, weekday: ${_this.weekday}, activityType: ${_this.activityType}, focuses: ${_this.focuses}, note: ${_this.note}, rounds: ${_this.rounds}, exercises: ${_this.exercises})';
}


}

/// @nodoc
abstract mixin class $PlanWorkoutCopyWith<$Res>  {
  factory $PlanWorkoutCopyWith(PlanWorkout value, $Res Function(PlanWorkout) _then) = _$PlanWorkoutCopyWithImpl;
@useResult
$Res call({
 String id, String name, int? weekday, String? activityType, List<WorkoutFocus> focuses, String? note, int? rounds, List<PlanExercise> exercises
});




}
/// @nodoc
class _$PlanWorkoutCopyWithImpl<$Res>
    implements $PlanWorkoutCopyWith<$Res> {
  _$PlanWorkoutCopyWithImpl(this._self, this._then);

  final PlanWorkout _self;
  final $Res Function(PlanWorkout) _then;

/// Create a copy of PlanWorkout
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? weekday = freezed,Object? activityType = freezed,Object? focuses = null,Object? note = freezed,Object? rounds = freezed,Object? exercises = null,}) {
  return _then(PlanWorkout(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,weekday: freezed == weekday ? _self.weekday : weekday // ignore: cast_nullable_to_non_nullable
as int?,activityType: freezed == activityType ? _self.activityType : activityType // ignore: cast_nullable_to_non_nullable
as String?,focuses: null == focuses ? _self.focuses : focuses // ignore: cast_nullable_to_non_nullable
as List<WorkoutFocus>,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,rounds: freezed == rounds ? _self.rounds : rounds // ignore: cast_nullable_to_non_nullable
as int?,exercises: null == exercises ? _self.exercises : exercises // ignore: cast_nullable_to_non_nullable
as List<PlanExercise>,
  ));
}

}


/// Adds pattern-matching-related methods to [PlanWorkout].
extension PlanWorkoutPatterns on PlanWorkout {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlanWorkout value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlanWorkout() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlanWorkout value)  $default,){
final _that = this;
switch (_that) {
case _PlanWorkout():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlanWorkout value)?  $default,){
final _that = this;
switch (_that) {
case _PlanWorkout() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  int? weekday,  String? activityType,  List<WorkoutFocus> focuses,  String? note,  int? rounds,  List<PlanExercise> exercises)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlanWorkout() when $default != null:
return $default(_that.id,_that.name,_that.weekday,_that.activityType,_that.focuses,_that.note,_that.rounds,_that.exercises);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  int? weekday,  String? activityType,  List<WorkoutFocus> focuses,  String? note,  int? rounds,  List<PlanExercise> exercises)  $default,) {final _that = this;
switch (_that) {
case _PlanWorkout():
return $default(_that.id,_that.name,_that.weekday,_that.activityType,_that.focuses,_that.note,_that.rounds,_that.exercises);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  int? weekday,  String? activityType,  List<WorkoutFocus> focuses,  String? note,  int? rounds,  List<PlanExercise> exercises)?  $default,) {final _that = this;
switch (_that) {
case _PlanWorkout() when $default != null:
return $default(_that.id,_that.name,_that.weekday,_that.activityType,_that.focuses,_that.note,_that.rounds,_that.exercises);case _:
  return null;

}
}

}

/// @nodoc


class _PlanWorkout extends PlanWorkout {
  const _PlanWorkout({required this.id, required this.name, this.weekday, this.activityType,  List<WorkoutFocus> focuses = const <WorkoutFocus>[], this.note, this.rounds,  List<PlanExercise> exercises = const <PlanExercise>[]}): _focuses = focuses,_exercises = exercises,super._();
  

/// Stable for its life ([newPlanWorkoutId]): sessions point at it.
@override final  String id;
/// What the plan calls it.
@override final  String name;
/// The day it's planned for, `DateTime.monday`..`sunday` (1 to 7), or
/// `null` for no fixed day.
@override final  int? weekday;
/// Its workout type, as Apple Health's code (`workoutTypeName`), or
/// `null` when it has none. It doesn't decide what the workout counts
/// toward: its plan item does.
@override final  String? activityType;
/// What it trains, in order, without duplicates ([withFocus]).
 final  List<WorkoutFocus> _focuses;
/// What it trains, in order, without duplicates ([withFocus]).
@override@JsonKey() List<WorkoutFocus> get focuses {
  if (_focuses is EqualUnmodifiableListView) return _focuses;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_focuses);
}

/// The plan's own note ("Skip if you swim that day").
@override final  String? note;
/// How many times round, for a circuit, 1 to [planMaxSets]. `null`: not
/// a circuit.
@override final  int? rounds;
/// The exercises, in the plan's order.
 final  List<PlanExercise> _exercises;
/// The exercises, in the plan's order.
@override@JsonKey() List<PlanExercise> get exercises {
  if (_exercises is EqualUnmodifiableListView) return _exercises;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_exercises);
}


/// Create a copy of PlanWorkout
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlanWorkoutCopyWith<_PlanWorkout> get copyWith => __$PlanWorkoutCopyWithImpl<_PlanWorkout>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlanWorkout&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.weekday, weekday) || other.weekday == weekday)&&(identical(other.activityType, activityType) || other.activityType == activityType)&&const DeepCollectionEquality().equals(other.focuses, _focuses)&&(identical(other.note, note) || other.note == note)&&(identical(other.rounds, rounds) || other.rounds == rounds)&&const DeepCollectionEquality().equals(other.exercises, _exercises));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,weekday,activityType,const DeepCollectionEquality().hash(_focuses),note,rounds,const DeepCollectionEquality().hash(_exercises));
}

@override
String toString() {
    return 'PlanWorkout(id: $id, name: $name, weekday: $weekday, activityType: $activityType, focuses: $focuses, note: $note, rounds: $rounds, exercises: $exercises)';
}


}

/// @nodoc
abstract mixin class _$PlanWorkoutCopyWith<$Res> implements $PlanWorkoutCopyWith<$Res> {
  factory _$PlanWorkoutCopyWith(_PlanWorkout value, $Res Function(_PlanWorkout) _then) = __$PlanWorkoutCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, int? weekday, String? activityType, List<WorkoutFocus> focuses, String? note, int? rounds, List<PlanExercise> exercises
});




}
/// @nodoc
class __$PlanWorkoutCopyWithImpl<$Res>
    implements _$PlanWorkoutCopyWith<$Res> {
  __$PlanWorkoutCopyWithImpl(this._self, this._then);

  final _PlanWorkout _self;
  final $Res Function(_PlanWorkout) _then;

/// Create a copy of PlanWorkout
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? weekday = freezed,Object? activityType = freezed,Object? focuses = null,Object? note = freezed,Object? rounds = freezed,Object? exercises = null,}) {
  return _then(_PlanWorkout(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,weekday: freezed == weekday ? _self.weekday : weekday // ignore: cast_nullable_to_non_nullable
as int?,activityType: freezed == activityType ? _self.activityType : activityType // ignore: cast_nullable_to_non_nullable
as String?,focuses: null == focuses ? _self._focuses : focuses // ignore: cast_nullable_to_non_nullable
as List<WorkoutFocus>,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,rounds: freezed == rounds ? _self.rounds : rounds // ignore: cast_nullable_to_non_nullable
as int?,exercises: null == exercises ? _self._exercises : exercises // ignore: cast_nullable_to_non_nullable
as List<PlanExercise>,
  ));
}


}

// dart format on
