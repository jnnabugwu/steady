// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'groups_week_notes.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$NoticedWave {

/// The wave's own day (`GroupWave.day`).
 DateTime get day;/// The day it was here when this iPhone first read about it. Today's
/// line shows it on that day only.
 DateTime get noticedOn;/// Whether the person has opened a group they share since.
 bool get opened;
/// Create a copy of NoticedWave
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NoticedWaveCopyWith<NoticedWave> get copyWith => _$NoticedWaveCopyWithImpl<NoticedWave>(this as NoticedWave, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as NoticedWave;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NoticedWave&&(identical(other.day, _this.day) || other.day == _this.day)&&(identical(other.noticedOn, _this.noticedOn) || other.noticedOn == _this.noticedOn)&&(identical(other.opened, _this.opened) || other.opened == _this.opened));
}


@override
int get hashCode {
  final _this = this as NoticedWave;
  return Object.hash(runtimeType,_this.day,_this.noticedOn,_this.opened);
}

@override
String toString() {
  final _this = this as NoticedWave;
  return 'NoticedWave(day: ${_this.day}, noticedOn: ${_this.noticedOn}, opened: ${_this.opened})';
}


}

/// @nodoc
abstract mixin class $NoticedWaveCopyWith<$Res>  {
  factory $NoticedWaveCopyWith(NoticedWave value, $Res Function(NoticedWave) _then) = _$NoticedWaveCopyWithImpl;
@useResult
$Res call({
 DateTime day, DateTime noticedOn, bool opened
});




}
/// @nodoc
class _$NoticedWaveCopyWithImpl<$Res>
    implements $NoticedWaveCopyWith<$Res> {
  _$NoticedWaveCopyWithImpl(this._self, this._then);

  final NoticedWave _self;
  final $Res Function(NoticedWave) _then;

/// Create a copy of NoticedWave
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? day = null,Object? noticedOn = null,Object? opened = null,}) {
  return _then(NoticedWave(
day: null == day ? _self.day : day // ignore: cast_nullable_to_non_nullable
as DateTime,noticedOn: null == noticedOn ? _self.noticedOn : noticedOn // ignore: cast_nullable_to_non_nullable
as DateTime,opened: null == opened ? _self.opened : opened // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [NoticedWave].
extension NoticedWavePatterns on NoticedWave {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _NoticedWave value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _NoticedWave() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _NoticedWave value)  $default,){
final _that = this;
switch (_that) {
case _NoticedWave():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _NoticedWave value)?  $default,){
final _that = this;
switch (_that) {
case _NoticedWave() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime day,  DateTime noticedOn,  bool opened)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _NoticedWave() when $default != null:
return $default(_that.day,_that.noticedOn,_that.opened);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime day,  DateTime noticedOn,  bool opened)  $default,) {final _that = this;
switch (_that) {
case _NoticedWave():
return $default(_that.day,_that.noticedOn,_that.opened);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime day,  DateTime noticedOn,  bool opened)?  $default,) {final _that = this;
switch (_that) {
case _NoticedWave() when $default != null:
return $default(_that.day,_that.noticedOn,_that.opened);case _:
  return null;

}
}

}

/// @nodoc


class _NoticedWave implements NoticedWave {
  const _NoticedWave({required this.day, required this.noticedOn, this.opened = false});
  

/// The wave's own day (`GroupWave.day`).
@override final  DateTime day;
/// The day it was here when this iPhone first read about it. Today's
/// line shows it on that day only.
@override final  DateTime noticedOn;
/// Whether the person has opened a group they share since.
@override@JsonKey() final  bool opened;

/// Create a copy of NoticedWave
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NoticedWaveCopyWith<_NoticedWave> get copyWith => __$NoticedWaveCopyWithImpl<_NoticedWave>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NoticedWave&&(identical(other.day, day) || other.day == day)&&(identical(other.noticedOn, noticedOn) || other.noticedOn == noticedOn)&&(identical(other.opened, opened) || other.opened == opened));
}


@override
int get hashCode {
    return Object.hash(runtimeType,day,noticedOn,opened);
}

@override
String toString() {
    return 'NoticedWave(day: $day, noticedOn: $noticedOn, opened: $opened)';
}


}

/// @nodoc
abstract mixin class _$NoticedWaveCopyWith<$Res> implements $NoticedWaveCopyWith<$Res> {
  factory _$NoticedWaveCopyWith(_NoticedWave value, $Res Function(_NoticedWave) _then) = __$NoticedWaveCopyWithImpl;
@override @useResult
$Res call({
 DateTime day, DateTime noticedOn, bool opened
});




}
/// @nodoc
class __$NoticedWaveCopyWithImpl<$Res>
    implements _$NoticedWaveCopyWith<$Res> {
  __$NoticedWaveCopyWithImpl(this._self, this._then);

  final _NoticedWave _self;
  final $Res Function(_NoticedWave) _then;

/// Create a copy of NoticedWave
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? day = null,Object? noticedOn = null,Object? opened = null,}) {
  return _then(_NoticedWave(
day: null == day ? _self.day : day // ignore: cast_nullable_to_non_nullable
as DateTime,noticedOn: null == noticedOn ? _self.noticedOn : noticedOn // ignore: cast_nullable_to_non_nullable
as DateTime,opened: null == opened ? _self.opened : opened // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$GroupsWeekNotes {

/// Group ID to the first day whose stone may be sent for it: the day the
/// person joined, as far as this iPhone knows.
 Map<String, DateTime> get joinedOn;/// Member ID to the last day the person waved at them from here. The
/// server never says which waves someone sent.
 Map<String, DateTime> get wavedOn;/// Member ID to the last wave noticed from them.
 Map<String, NoticedWave> get noticed;
/// Create a copy of GroupsWeekNotes
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GroupsWeekNotesCopyWith<GroupsWeekNotes> get copyWith => _$GroupsWeekNotesCopyWithImpl<GroupsWeekNotes>(this as GroupsWeekNotes, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GroupsWeekNotes;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GroupsWeekNotes&&const DeepCollectionEquality().equals(other.joinedOn, _this.joinedOn)&&const DeepCollectionEquality().equals(other.wavedOn, _this.wavedOn)&&const DeepCollectionEquality().equals(other.noticed, _this.noticed));
}


@override
int get hashCode {
  final _this = this as GroupsWeekNotes;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.joinedOn),const DeepCollectionEquality().hash(_this.wavedOn),const DeepCollectionEquality().hash(_this.noticed));
}

@override
String toString() {
  final _this = this as GroupsWeekNotes;
  return 'GroupsWeekNotes(joinedOn: ${_this.joinedOn}, wavedOn: ${_this.wavedOn}, noticed: ${_this.noticed})';
}


}

/// @nodoc
abstract mixin class $GroupsWeekNotesCopyWith<$Res>  {
  factory $GroupsWeekNotesCopyWith(GroupsWeekNotes value, $Res Function(GroupsWeekNotes) _then) = _$GroupsWeekNotesCopyWithImpl;
@useResult
$Res call({
 Map<String, DateTime> joinedOn, Map<String, DateTime> wavedOn, Map<String, NoticedWave> noticed
});




}
/// @nodoc
class _$GroupsWeekNotesCopyWithImpl<$Res>
    implements $GroupsWeekNotesCopyWith<$Res> {
  _$GroupsWeekNotesCopyWithImpl(this._self, this._then);

  final GroupsWeekNotes _self;
  final $Res Function(GroupsWeekNotes) _then;

/// Create a copy of GroupsWeekNotes
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? joinedOn = null,Object? wavedOn = null,Object? noticed = null,}) {
  return _then(GroupsWeekNotes(
joinedOn: null == joinedOn ? _self.joinedOn : joinedOn // ignore: cast_nullable_to_non_nullable
as Map<String, DateTime>,wavedOn: null == wavedOn ? _self.wavedOn : wavedOn // ignore: cast_nullable_to_non_nullable
as Map<String, DateTime>,noticed: null == noticed ? _self.noticed : noticed // ignore: cast_nullable_to_non_nullable
as Map<String, NoticedWave>,
  ));
}

}


/// Adds pattern-matching-related methods to [GroupsWeekNotes].
extension GroupsWeekNotesPatterns on GroupsWeekNotes {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GroupsWeekNotes value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GroupsWeekNotes() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GroupsWeekNotes value)  $default,){
final _that = this;
switch (_that) {
case _GroupsWeekNotes():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GroupsWeekNotes value)?  $default,){
final _that = this;
switch (_that) {
case _GroupsWeekNotes() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Map<String, DateTime> joinedOn,  Map<String, DateTime> wavedOn,  Map<String, NoticedWave> noticed)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GroupsWeekNotes() when $default != null:
return $default(_that.joinedOn,_that.wavedOn,_that.noticed);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Map<String, DateTime> joinedOn,  Map<String, DateTime> wavedOn,  Map<String, NoticedWave> noticed)  $default,) {final _that = this;
switch (_that) {
case _GroupsWeekNotes():
return $default(_that.joinedOn,_that.wavedOn,_that.noticed);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Map<String, DateTime> joinedOn,  Map<String, DateTime> wavedOn,  Map<String, NoticedWave> noticed)?  $default,) {final _that = this;
switch (_that) {
case _GroupsWeekNotes() when $default != null:
return $default(_that.joinedOn,_that.wavedOn,_that.noticed);case _:
  return null;

}
}

}

/// @nodoc


class _GroupsWeekNotes implements GroupsWeekNotes {
  const _GroupsWeekNotes({ Map<String, DateTime> joinedOn = const <String, DateTime>{},  Map<String, DateTime> wavedOn = const <String, DateTime>{},  Map<String, NoticedWave> noticed = const <String, NoticedWave>{}}): _joinedOn = joinedOn,_wavedOn = wavedOn,_noticed = noticed;
  

/// Group ID to the first day whose stone may be sent for it: the day the
/// person joined, as far as this iPhone knows.
 final  Map<String, DateTime> _joinedOn;
/// Group ID to the first day whose stone may be sent for it: the day the
/// person joined, as far as this iPhone knows.
@override@JsonKey() Map<String, DateTime> get joinedOn {
  if (_joinedOn is EqualUnmodifiableMapView) return _joinedOn;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_joinedOn);
}

/// Member ID to the last day the person waved at them from here. The
/// server never says which waves someone sent.
 final  Map<String, DateTime> _wavedOn;
/// Member ID to the last day the person waved at them from here. The
/// server never says which waves someone sent.
@override@JsonKey() Map<String, DateTime> get wavedOn {
  if (_wavedOn is EqualUnmodifiableMapView) return _wavedOn;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_wavedOn);
}

/// Member ID to the last wave noticed from them.
 final  Map<String, NoticedWave> _noticed;
/// Member ID to the last wave noticed from them.
@override@JsonKey() Map<String, NoticedWave> get noticed {
  if (_noticed is EqualUnmodifiableMapView) return _noticed;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_noticed);
}


/// Create a copy of GroupsWeekNotes
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GroupsWeekNotesCopyWith<_GroupsWeekNotes> get copyWith => __$GroupsWeekNotesCopyWithImpl<_GroupsWeekNotes>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GroupsWeekNotes&&const DeepCollectionEquality().equals(other.joinedOn, _joinedOn)&&const DeepCollectionEquality().equals(other.wavedOn, _wavedOn)&&const DeepCollectionEquality().equals(other.noticed, _noticed));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_joinedOn),const DeepCollectionEquality().hash(_wavedOn),const DeepCollectionEquality().hash(_noticed));
}

@override
String toString() {
    return 'GroupsWeekNotes(joinedOn: $joinedOn, wavedOn: $wavedOn, noticed: $noticed)';
}


}

/// @nodoc
abstract mixin class _$GroupsWeekNotesCopyWith<$Res> implements $GroupsWeekNotesCopyWith<$Res> {
  factory _$GroupsWeekNotesCopyWith(_GroupsWeekNotes value, $Res Function(_GroupsWeekNotes) _then) = __$GroupsWeekNotesCopyWithImpl;
@override @useResult
$Res call({
 Map<String, DateTime> joinedOn, Map<String, DateTime> wavedOn, Map<String, NoticedWave> noticed
});




}
/// @nodoc
class __$GroupsWeekNotesCopyWithImpl<$Res>
    implements _$GroupsWeekNotesCopyWith<$Res> {
  __$GroupsWeekNotesCopyWithImpl(this._self, this._then);

  final _GroupsWeekNotes _self;
  final $Res Function(_GroupsWeekNotes) _then;

/// Create a copy of GroupsWeekNotes
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? joinedOn = null,Object? wavedOn = null,Object? noticed = null,}) {
  return _then(_GroupsWeekNotes(
joinedOn: null == joinedOn ? _self._joinedOn : joinedOn // ignore: cast_nullable_to_non_nullable
as Map<String, DateTime>,wavedOn: null == wavedOn ? _self._wavedOn : wavedOn // ignore: cast_nullable_to_non_nullable
as Map<String, DateTime>,noticed: null == noticed ? _self._noticed : noticed // ignore: cast_nullable_to_non_nullable
as Map<String, NoticedWave>,
  ));
}


}

// dart format on
