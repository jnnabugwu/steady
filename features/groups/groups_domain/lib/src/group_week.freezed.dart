// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'group_week.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$StoneWeek {

/// The week's Friday, at local midnight (`weekStartFor`).
 DateTime get start;/// The days with a stone, each at local midnight.
 Map<DateTime, GroupStone> get stones;
/// Create a copy of StoneWeek
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StoneWeekCopyWith<StoneWeek> get copyWith => _$StoneWeekCopyWithImpl<StoneWeek>(this as StoneWeek, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as StoneWeek;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StoneWeek&&(identical(other.start, _this.start) || other.start == _this.start)&&const DeepCollectionEquality().equals(other.stones, _this.stones));
}


@override
int get hashCode {
  final _this = this as StoneWeek;
  return Object.hash(runtimeType,_this.start,const DeepCollectionEquality().hash(_this.stones));
}

@override
String toString() {
  final _this = this as StoneWeek;
  return 'StoneWeek(start: ${_this.start}, stones: ${_this.stones})';
}


}

/// @nodoc
abstract mixin class $StoneWeekCopyWith<$Res>  {
  factory $StoneWeekCopyWith(StoneWeek value, $Res Function(StoneWeek) _then) = _$StoneWeekCopyWithImpl;
@useResult
$Res call({
 DateTime start, Map<DateTime, GroupStone> stones
});




}
/// @nodoc
class _$StoneWeekCopyWithImpl<$Res>
    implements $StoneWeekCopyWith<$Res> {
  _$StoneWeekCopyWithImpl(this._self, this._then);

  final StoneWeek _self;
  final $Res Function(StoneWeek) _then;

/// Create a copy of StoneWeek
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? start = null,Object? stones = null,}) {
  return _then(StoneWeek(
start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as DateTime,stones: null == stones ? _self.stones : stones // ignore: cast_nullable_to_non_nullable
as Map<DateTime, GroupStone>,
  ));
}

}


/// Adds pattern-matching-related methods to [StoneWeek].
extension StoneWeekPatterns on StoneWeek {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StoneWeek value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StoneWeek() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StoneWeek value)  $default,){
final _that = this;
switch (_that) {
case _StoneWeek():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StoneWeek value)?  $default,){
final _that = this;
switch (_that) {
case _StoneWeek() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime start,  Map<DateTime, GroupStone> stones)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StoneWeek() when $default != null:
return $default(_that.start,_that.stones);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime start,  Map<DateTime, GroupStone> stones)  $default,) {final _that = this;
switch (_that) {
case _StoneWeek():
return $default(_that.start,_that.stones);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime start,  Map<DateTime, GroupStone> stones)?  $default,) {final _that = this;
switch (_that) {
case _StoneWeek() when $default != null:
return $default(_that.start,_that.stones);case _:
  return null;

}
}

}

/// @nodoc


class _StoneWeek implements StoneWeek {
  const _StoneWeek({required this.start, required  Map<DateTime, GroupStone> stones}): _stones = stones;
  

/// The week's Friday, at local midnight (`weekStartFor`).
@override final  DateTime start;
/// The days with a stone, each at local midnight.
 final  Map<DateTime, GroupStone> _stones;
/// The days with a stone, each at local midnight.
@override Map<DateTime, GroupStone> get stones {
  if (_stones is EqualUnmodifiableMapView) return _stones;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_stones);
}


/// Create a copy of StoneWeek
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StoneWeekCopyWith<_StoneWeek> get copyWith => __$StoneWeekCopyWithImpl<_StoneWeek>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StoneWeek&&(identical(other.start, start) || other.start == start)&&const DeepCollectionEquality().equals(other.stones, _stones));
}


@override
int get hashCode {
    return Object.hash(runtimeType,start,const DeepCollectionEquality().hash(_stones));
}

@override
String toString() {
    return 'StoneWeek(start: $start, stones: $stones)';
}


}

/// @nodoc
abstract mixin class _$StoneWeekCopyWith<$Res> implements $StoneWeekCopyWith<$Res> {
  factory _$StoneWeekCopyWith(_StoneWeek value, $Res Function(_StoneWeek) _then) = __$StoneWeekCopyWithImpl;
@override @useResult
$Res call({
 DateTime start, Map<DateTime, GroupStone> stones
});




}
/// @nodoc
class __$StoneWeekCopyWithImpl<$Res>
    implements _$StoneWeekCopyWith<$Res> {
  __$StoneWeekCopyWithImpl(this._self, this._then);

  final _StoneWeek _self;
  final $Res Function(_StoneWeek) _then;

/// Create a copy of StoneWeek
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? start = null,Object? stones = null,}) {
  return _then(_StoneWeek(
start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as DateTime,stones: null == stones ? _self._stones : stones // ignore: cast_nullable_to_non_nullable
as Map<DateTime, GroupStone>,
  ));
}


}

/// @nodoc
mixin _$PersonWeek {

/// Their random member ID. Never shown, logged or recorded.
 String get memberId;/// The name they chose.
 String get name;/// Their days with a stone, at local midnight. A day that isn't here has
/// none, and the server never says why.
 Map<DateTime, GroupStone> get stones;
/// Create a copy of PersonWeek
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PersonWeekCopyWith<PersonWeek> get copyWith => _$PersonWeekCopyWithImpl<PersonWeek>(this as PersonWeek, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PersonWeek;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PersonWeek&&(identical(other.memberId, _this.memberId) || other.memberId == _this.memberId)&&(identical(other.name, _this.name) || other.name == _this.name)&&const DeepCollectionEquality().equals(other.stones, _this.stones));
}


@override
int get hashCode {
  final _this = this as PersonWeek;
  return Object.hash(runtimeType,_this.memberId,_this.name,const DeepCollectionEquality().hash(_this.stones));
}

@override
String toString() {
  final _this = this as PersonWeek;
  return 'PersonWeek(memberId: ${_this.memberId}, name: ${_this.name}, stones: ${_this.stones})';
}


}

/// @nodoc
abstract mixin class $PersonWeekCopyWith<$Res>  {
  factory $PersonWeekCopyWith(PersonWeek value, $Res Function(PersonWeek) _then) = _$PersonWeekCopyWithImpl;
@useResult
$Res call({
 String memberId, String name, Map<DateTime, GroupStone> stones
});




}
/// @nodoc
class _$PersonWeekCopyWithImpl<$Res>
    implements $PersonWeekCopyWith<$Res> {
  _$PersonWeekCopyWithImpl(this._self, this._then);

  final PersonWeek _self;
  final $Res Function(PersonWeek) _then;

/// Create a copy of PersonWeek
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? memberId = null,Object? name = null,Object? stones = null,}) {
  return _then(PersonWeek(
memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,stones: null == stones ? _self.stones : stones // ignore: cast_nullable_to_non_nullable
as Map<DateTime, GroupStone>,
  ));
}

}


/// Adds pattern-matching-related methods to [PersonWeek].
extension PersonWeekPatterns on PersonWeek {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PersonWeek value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PersonWeek() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PersonWeek value)  $default,){
final _that = this;
switch (_that) {
case _PersonWeek():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PersonWeek value)?  $default,){
final _that = this;
switch (_that) {
case _PersonWeek() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String memberId,  String name,  Map<DateTime, GroupStone> stones)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PersonWeek() when $default != null:
return $default(_that.memberId,_that.name,_that.stones);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String memberId,  String name,  Map<DateTime, GroupStone> stones)  $default,) {final _that = this;
switch (_that) {
case _PersonWeek():
return $default(_that.memberId,_that.name,_that.stones);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String memberId,  String name,  Map<DateTime, GroupStone> stones)?  $default,) {final _that = this;
switch (_that) {
case _PersonWeek() when $default != null:
return $default(_that.memberId,_that.name,_that.stones);case _:
  return null;

}
}

}

/// @nodoc


class _PersonWeek implements PersonWeek {
  const _PersonWeek({required this.memberId, required this.name, required  Map<DateTime, GroupStone> stones}): _stones = stones;
  

/// Their random member ID. Never shown, logged or recorded.
@override final  String memberId;
/// The name they chose.
@override final  String name;
/// Their days with a stone, at local midnight. A day that isn't here has
/// none, and the server never says why.
 final  Map<DateTime, GroupStone> _stones;
/// Their days with a stone, at local midnight. A day that isn't here has
/// none, and the server never says why.
@override Map<DateTime, GroupStone> get stones {
  if (_stones is EqualUnmodifiableMapView) return _stones;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_stones);
}


/// Create a copy of PersonWeek
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PersonWeekCopyWith<_PersonWeek> get copyWith => __$PersonWeekCopyWithImpl<_PersonWeek>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PersonWeek&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.name, name) || other.name == name)&&const DeepCollectionEquality().equals(other.stones, _stones));
}


@override
int get hashCode {
    return Object.hash(runtimeType,memberId,name,const DeepCollectionEquality().hash(_stones));
}

@override
String toString() {
    return 'PersonWeek(memberId: $memberId, name: $name, stones: $stones)';
}


}

/// @nodoc
abstract mixin class _$PersonWeekCopyWith<$Res> implements $PersonWeekCopyWith<$Res> {
  factory _$PersonWeekCopyWith(_PersonWeek value, $Res Function(_PersonWeek) _then) = __$PersonWeekCopyWithImpl;
@override @useResult
$Res call({
 String memberId, String name, Map<DateTime, GroupStone> stones
});




}
/// @nodoc
class __$PersonWeekCopyWithImpl<$Res>
    implements _$PersonWeekCopyWith<$Res> {
  __$PersonWeekCopyWithImpl(this._self, this._then);

  final _PersonWeek _self;
  final $Res Function(_PersonWeek) _then;

/// Create a copy of PersonWeek
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? memberId = null,Object? name = null,Object? stones = null,}) {
  return _then(_PersonWeek(
memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,stones: null == stones ? _self._stones : stones // ignore: cast_nullable_to_non_nullable
as Map<DateTime, GroupStone>,
  ));
}


}

/// @nodoc
mixin _$GroupWeek {

/// The week's Friday, at local midnight.
 DateTime get start;/// Everyone in the group, longest-standing first, the person included.
 List<PersonWeek> get people;
/// Create a copy of GroupWeek
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GroupWeekCopyWith<GroupWeek> get copyWith => _$GroupWeekCopyWithImpl<GroupWeek>(this as GroupWeek, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GroupWeek;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GroupWeek&&(identical(other.start, _this.start) || other.start == _this.start)&&const DeepCollectionEquality().equals(other.people, _this.people));
}


@override
int get hashCode {
  final _this = this as GroupWeek;
  return Object.hash(runtimeType,_this.start,const DeepCollectionEquality().hash(_this.people));
}

@override
String toString() {
  final _this = this as GroupWeek;
  return 'GroupWeek(start: ${_this.start}, people: ${_this.people})';
}


}

/// @nodoc
abstract mixin class $GroupWeekCopyWith<$Res>  {
  factory $GroupWeekCopyWith(GroupWeek value, $Res Function(GroupWeek) _then) = _$GroupWeekCopyWithImpl;
@useResult
$Res call({
 DateTime start, List<PersonWeek> people
});




}
/// @nodoc
class _$GroupWeekCopyWithImpl<$Res>
    implements $GroupWeekCopyWith<$Res> {
  _$GroupWeekCopyWithImpl(this._self, this._then);

  final GroupWeek _self;
  final $Res Function(GroupWeek) _then;

/// Create a copy of GroupWeek
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? start = null,Object? people = null,}) {
  return _then(GroupWeek(
start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as DateTime,people: null == people ? _self.people : people // ignore: cast_nullable_to_non_nullable
as List<PersonWeek>,
  ));
}

}


/// Adds pattern-matching-related methods to [GroupWeek].
extension GroupWeekPatterns on GroupWeek {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GroupWeek value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GroupWeek() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GroupWeek value)  $default,){
final _that = this;
switch (_that) {
case _GroupWeek():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GroupWeek value)?  $default,){
final _that = this;
switch (_that) {
case _GroupWeek() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime start,  List<PersonWeek> people)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GroupWeek() when $default != null:
return $default(_that.start,_that.people);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime start,  List<PersonWeek> people)  $default,) {final _that = this;
switch (_that) {
case _GroupWeek():
return $default(_that.start,_that.people);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime start,  List<PersonWeek> people)?  $default,) {final _that = this;
switch (_that) {
case _GroupWeek() when $default != null:
return $default(_that.start,_that.people);case _:
  return null;

}
}

}

/// @nodoc


class _GroupWeek extends GroupWeek {
  const _GroupWeek({required this.start, required  List<PersonWeek> people}): _people = people,super._();
  

/// The week's Friday, at local midnight.
@override final  DateTime start;
/// Everyone in the group, longest-standing first, the person included.
 final  List<PersonWeek> _people;
/// Everyone in the group, longest-standing first, the person included.
@override List<PersonWeek> get people {
  if (_people is EqualUnmodifiableListView) return _people;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_people);
}


/// Create a copy of GroupWeek
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GroupWeekCopyWith<_GroupWeek> get copyWith => __$GroupWeekCopyWithImpl<_GroupWeek>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GroupWeek&&(identical(other.start, start) || other.start == start)&&const DeepCollectionEquality().equals(other.people, _people));
}


@override
int get hashCode {
    return Object.hash(runtimeType,start,const DeepCollectionEquality().hash(_people));
}

@override
String toString() {
    return 'GroupWeek(start: $start, people: $people)';
}


}

/// @nodoc
abstract mixin class _$GroupWeekCopyWith<$Res> implements $GroupWeekCopyWith<$Res> {
  factory _$GroupWeekCopyWith(_GroupWeek value, $Res Function(_GroupWeek) _then) = __$GroupWeekCopyWithImpl;
@override @useResult
$Res call({
 DateTime start, List<PersonWeek> people
});




}
/// @nodoc
class __$GroupWeekCopyWithImpl<$Res>
    implements _$GroupWeekCopyWith<$Res> {
  __$GroupWeekCopyWithImpl(this._self, this._then);

  final _GroupWeek _self;
  final $Res Function(_GroupWeek) _then;

/// Create a copy of GroupWeek
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? start = null,Object? people = null,}) {
  return _then(_GroupWeek(
start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as DateTime,people: null == people ? _self._people : people // ignore: cast_nullable_to_non_nullable
as List<PersonWeek>,
  ));
}


}

/// @nodoc
mixin _$GroupWave {

/// Who waved.
 String get memberId;/// Their name.
 String get name;/// The groups the two of them share.
 List<String> get groupIds;/// The day it was where **they** are, which can be the person's
/// yesterday or tomorrow.
 DateTime get day;/// What came with it. `null` for a plain wave, and for something this
/// version of Steady doesn't know.
 WaveExtra? get extra;
/// Create a copy of GroupWave
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GroupWaveCopyWith<GroupWave> get copyWith => _$GroupWaveCopyWithImpl<GroupWave>(this as GroupWave, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GroupWave;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GroupWave&&(identical(other.memberId, _this.memberId) || other.memberId == _this.memberId)&&(identical(other.name, _this.name) || other.name == _this.name)&&const DeepCollectionEquality().equals(other.groupIds, _this.groupIds)&&(identical(other.day, _this.day) || other.day == _this.day)&&(identical(other.extra, _this.extra) || other.extra == _this.extra));
}


@override
int get hashCode {
  final _this = this as GroupWave;
  return Object.hash(runtimeType,_this.memberId,_this.name,const DeepCollectionEquality().hash(_this.groupIds),_this.day,_this.extra);
}

@override
String toString() {
  final _this = this as GroupWave;
  return 'GroupWave(memberId: ${_this.memberId}, name: ${_this.name}, groupIds: ${_this.groupIds}, day: ${_this.day}, extra: ${_this.extra})';
}


}

/// @nodoc
abstract mixin class $GroupWaveCopyWith<$Res>  {
  factory $GroupWaveCopyWith(GroupWave value, $Res Function(GroupWave) _then) = _$GroupWaveCopyWithImpl;
@useResult
$Res call({
 String memberId, String name, List<String> groupIds, DateTime day, WaveExtra? extra
});




}
/// @nodoc
class _$GroupWaveCopyWithImpl<$Res>
    implements $GroupWaveCopyWith<$Res> {
  _$GroupWaveCopyWithImpl(this._self, this._then);

  final GroupWave _self;
  final $Res Function(GroupWave) _then;

/// Create a copy of GroupWave
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? memberId = null,Object? name = null,Object? groupIds = null,Object? day = null,Object? extra = freezed,}) {
  return _then(GroupWave(
memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,groupIds: null == groupIds ? _self.groupIds : groupIds // ignore: cast_nullable_to_non_nullable
as List<String>,day: null == day ? _self.day : day // ignore: cast_nullable_to_non_nullable
as DateTime,extra: freezed == extra ? _self.extra : extra // ignore: cast_nullable_to_non_nullable
as WaveExtra?,
  ));
}

}


/// Adds pattern-matching-related methods to [GroupWave].
extension GroupWavePatterns on GroupWave {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GroupWave value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GroupWave() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GroupWave value)  $default,){
final _that = this;
switch (_that) {
case _GroupWave():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GroupWave value)?  $default,){
final _that = this;
switch (_that) {
case _GroupWave() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String memberId,  String name,  List<String> groupIds,  DateTime day,  WaveExtra? extra)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GroupWave() when $default != null:
return $default(_that.memberId,_that.name,_that.groupIds,_that.day,_that.extra);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String memberId,  String name,  List<String> groupIds,  DateTime day,  WaveExtra? extra)  $default,) {final _that = this;
switch (_that) {
case _GroupWave():
return $default(_that.memberId,_that.name,_that.groupIds,_that.day,_that.extra);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String memberId,  String name,  List<String> groupIds,  DateTime day,  WaveExtra? extra)?  $default,) {final _that = this;
switch (_that) {
case _GroupWave() when $default != null:
return $default(_that.memberId,_that.name,_that.groupIds,_that.day,_that.extra);case _:
  return null;

}
}

}

/// @nodoc


class _GroupWave implements GroupWave {
  const _GroupWave({required this.memberId, required this.name, required  List<String> groupIds, required this.day, this.extra}): _groupIds = groupIds;
  

/// Who waved.
@override final  String memberId;
/// Their name.
@override final  String name;
/// The groups the two of them share.
 final  List<String> _groupIds;
/// The groups the two of them share.
@override List<String> get groupIds {
  if (_groupIds is EqualUnmodifiableListView) return _groupIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_groupIds);
}

/// The day it was where **they** are, which can be the person's
/// yesterday or tomorrow.
@override final  DateTime day;
/// What came with it. `null` for a plain wave, and for something this
/// version of Steady doesn't know.
@override final  WaveExtra? extra;

/// Create a copy of GroupWave
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GroupWaveCopyWith<_GroupWave> get copyWith => __$GroupWaveCopyWithImpl<_GroupWave>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GroupWave&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.name, name) || other.name == name)&&const DeepCollectionEquality().equals(other.groupIds, _groupIds)&&(identical(other.day, day) || other.day == day)&&(identical(other.extra, extra) || other.extra == extra));
}


@override
int get hashCode {
    return Object.hash(runtimeType,memberId,name,const DeepCollectionEquality().hash(_groupIds),day,extra);
}

@override
String toString() {
    return 'GroupWave(memberId: $memberId, name: $name, groupIds: $groupIds, day: $day, extra: $extra)';
}


}

/// @nodoc
abstract mixin class _$GroupWaveCopyWith<$Res> implements $GroupWaveCopyWith<$Res> {
  factory _$GroupWaveCopyWith(_GroupWave value, $Res Function(_GroupWave) _then) = __$GroupWaveCopyWithImpl;
@override @useResult
$Res call({
 String memberId, String name, List<String> groupIds, DateTime day, WaveExtra? extra
});




}
/// @nodoc
class __$GroupWaveCopyWithImpl<$Res>
    implements _$GroupWaveCopyWith<$Res> {
  __$GroupWaveCopyWithImpl(this._self, this._then);

  final _GroupWave _self;
  final $Res Function(_GroupWave) _then;

/// Create a copy of GroupWave
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? memberId = null,Object? name = null,Object? groupIds = null,Object? day = null,Object? extra = freezed,}) {
  return _then(_GroupWave(
memberId: null == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,groupIds: null == groupIds ? _self._groupIds : groupIds // ignore: cast_nullable_to_non_nullable
as List<String>,day: null == day ? _self.day : day // ignore: cast_nullable_to_non_nullable
as DateTime,extra: freezed == extra ? _self.extra : extra // ignore: cast_nullable_to_non_nullable
as WaveExtra?,
  ));
}


}

// dart format on
