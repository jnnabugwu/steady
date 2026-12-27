// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'friend_group.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$GroupMember {

/// Their random member ID. Never shown, logged or recorded.
 String get id;/// The name they chose.
 String get name;/// Whether they run the group.
 bool get runsGroup;
/// Create a copy of GroupMember
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GroupMemberCopyWith<GroupMember> get copyWith => _$GroupMemberCopyWithImpl<GroupMember>(this as GroupMember, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GroupMember;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GroupMember&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.runsGroup, _this.runsGroup) || other.runsGroup == _this.runsGroup));
}


@override
int get hashCode {
  final _this = this as GroupMember;
  return Object.hash(runtimeType,_this.id,_this.name,_this.runsGroup);
}

@override
String toString() {
  final _this = this as GroupMember;
  return 'GroupMember(id: ${_this.id}, name: ${_this.name}, runsGroup: ${_this.runsGroup})';
}


}

/// @nodoc
abstract mixin class $GroupMemberCopyWith<$Res>  {
  factory $GroupMemberCopyWith(GroupMember value, $Res Function(GroupMember) _then) = _$GroupMemberCopyWithImpl;
@useResult
$Res call({
 String id, String name, bool runsGroup
});




}
/// @nodoc
class _$GroupMemberCopyWithImpl<$Res>
    implements $GroupMemberCopyWith<$Res> {
  _$GroupMemberCopyWithImpl(this._self, this._then);

  final GroupMember _self;
  final $Res Function(GroupMember) _then;

/// Create a copy of GroupMember
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? runsGroup = null,}) {
  return _then(GroupMember(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,runsGroup: null == runsGroup ? _self.runsGroup : runsGroup // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [GroupMember].
extension GroupMemberPatterns on GroupMember {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GroupMember value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GroupMember() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GroupMember value)  $default,){
final _that = this;
switch (_that) {
case _GroupMember():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GroupMember value)?  $default,){
final _that = this;
switch (_that) {
case _GroupMember() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  bool runsGroup)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GroupMember() when $default != null:
return $default(_that.id,_that.name,_that.runsGroup);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  bool runsGroup)  $default,) {final _that = this;
switch (_that) {
case _GroupMember():
return $default(_that.id,_that.name,_that.runsGroup);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  bool runsGroup)?  $default,) {final _that = this;
switch (_that) {
case _GroupMember() when $default != null:
return $default(_that.id,_that.name,_that.runsGroup);case _:
  return null;

}
}

}

/// @nodoc


class _GroupMember implements GroupMember {
  const _GroupMember({required this.id, required this.name, required this.runsGroup});
  

/// Their random member ID. Never shown, logged or recorded.
@override final  String id;
/// The name they chose.
@override final  String name;
/// Whether they run the group.
@override final  bool runsGroup;

/// Create a copy of GroupMember
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GroupMemberCopyWith<_GroupMember> get copyWith => __$GroupMemberCopyWithImpl<_GroupMember>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GroupMember&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.runsGroup, runsGroup) || other.runsGroup == runsGroup));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,runsGroup);
}

@override
String toString() {
    return 'GroupMember(id: $id, name: $name, runsGroup: $runsGroup)';
}


}

/// @nodoc
abstract mixin class _$GroupMemberCopyWith<$Res> implements $GroupMemberCopyWith<$Res> {
  factory _$GroupMemberCopyWith(_GroupMember value, $Res Function(_GroupMember) _then) = __$GroupMemberCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, bool runsGroup
});




}
/// @nodoc
class __$GroupMemberCopyWithImpl<$Res>
    implements _$GroupMemberCopyWith<$Res> {
  __$GroupMemberCopyWithImpl(this._self, this._then);

  final _GroupMember _self;
  final $Res Function(_GroupMember) _then;

/// Create a copy of GroupMember
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? runsGroup = null,}) {
  return _then(_GroupMember(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,runsGroup: null == runsGroup ? _self.runsGroup : runsGroup // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$GroupRunning {

/// When the group's invite code stops working, or `null` with none that
/// works. The server never says the code itself again.
 DateTime? get inviteExpiresAt;/// Who takes over if they go, or `null` for no choice.
 String? get nextMemberId;/// Whether they took the group over and haven't been told yet.
 bool get tookOver;/// Whether the group's name was changed to "Group" after a report. A new
/// name ends it.
 bool get nameReset;
/// Create a copy of GroupRunning
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GroupRunningCopyWith<GroupRunning> get copyWith => _$GroupRunningCopyWithImpl<GroupRunning>(this as GroupRunning, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GroupRunning;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GroupRunning&&(identical(other.inviteExpiresAt, _this.inviteExpiresAt) || other.inviteExpiresAt == _this.inviteExpiresAt)&&(identical(other.nextMemberId, _this.nextMemberId) || other.nextMemberId == _this.nextMemberId)&&(identical(other.tookOver, _this.tookOver) || other.tookOver == _this.tookOver)&&(identical(other.nameReset, _this.nameReset) || other.nameReset == _this.nameReset));
}


@override
int get hashCode {
  final _this = this as GroupRunning;
  return Object.hash(runtimeType,_this.inviteExpiresAt,_this.nextMemberId,_this.tookOver,_this.nameReset);
}

@override
String toString() {
  final _this = this as GroupRunning;
  return 'GroupRunning(inviteExpiresAt: ${_this.inviteExpiresAt}, nextMemberId: ${_this.nextMemberId}, tookOver: ${_this.tookOver}, nameReset: ${_this.nameReset})';
}


}

/// @nodoc
abstract mixin class $GroupRunningCopyWith<$Res>  {
  factory $GroupRunningCopyWith(GroupRunning value, $Res Function(GroupRunning) _then) = _$GroupRunningCopyWithImpl;
@useResult
$Res call({
 DateTime? inviteExpiresAt, String? nextMemberId, bool tookOver, bool nameReset
});




}
/// @nodoc
class _$GroupRunningCopyWithImpl<$Res>
    implements $GroupRunningCopyWith<$Res> {
  _$GroupRunningCopyWithImpl(this._self, this._then);

  final GroupRunning _self;
  final $Res Function(GroupRunning) _then;

/// Create a copy of GroupRunning
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? inviteExpiresAt = freezed,Object? nextMemberId = freezed,Object? tookOver = null,Object? nameReset = null,}) {
  return _then(GroupRunning(
inviteExpiresAt: freezed == inviteExpiresAt ? _self.inviteExpiresAt : inviteExpiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,nextMemberId: freezed == nextMemberId ? _self.nextMemberId : nextMemberId // ignore: cast_nullable_to_non_nullable
as String?,tookOver: null == tookOver ? _self.tookOver : tookOver // ignore: cast_nullable_to_non_nullable
as bool,nameReset: null == nameReset ? _self.nameReset : nameReset // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [GroupRunning].
extension GroupRunningPatterns on GroupRunning {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GroupRunning value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GroupRunning() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GroupRunning value)  $default,){
final _that = this;
switch (_that) {
case _GroupRunning():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GroupRunning value)?  $default,){
final _that = this;
switch (_that) {
case _GroupRunning() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime? inviteExpiresAt,  String? nextMemberId,  bool tookOver,  bool nameReset)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GroupRunning() when $default != null:
return $default(_that.inviteExpiresAt,_that.nextMemberId,_that.tookOver,_that.nameReset);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime? inviteExpiresAt,  String? nextMemberId,  bool tookOver,  bool nameReset)  $default,) {final _that = this;
switch (_that) {
case _GroupRunning():
return $default(_that.inviteExpiresAt,_that.nextMemberId,_that.tookOver,_that.nameReset);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime? inviteExpiresAt,  String? nextMemberId,  bool tookOver,  bool nameReset)?  $default,) {final _that = this;
switch (_that) {
case _GroupRunning() when $default != null:
return $default(_that.inviteExpiresAt,_that.nextMemberId,_that.tookOver,_that.nameReset);case _:
  return null;

}
}

}

/// @nodoc


class _GroupRunning implements GroupRunning {
  const _GroupRunning({this.inviteExpiresAt, this.nextMemberId, this.tookOver = false, this.nameReset = false});
  

/// When the group's invite code stops working, or `null` with none that
/// works. The server never says the code itself again.
@override final  DateTime? inviteExpiresAt;
/// Who takes over if they go, or `null` for no choice.
@override final  String? nextMemberId;
/// Whether they took the group over and haven't been told yet.
@override@JsonKey() final  bool tookOver;
/// Whether the group's name was changed to "Group" after a report. A new
/// name ends it.
@override@JsonKey() final  bool nameReset;

/// Create a copy of GroupRunning
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GroupRunningCopyWith<_GroupRunning> get copyWith => __$GroupRunningCopyWithImpl<_GroupRunning>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GroupRunning&&(identical(other.inviteExpiresAt, inviteExpiresAt) || other.inviteExpiresAt == inviteExpiresAt)&&(identical(other.nextMemberId, nextMemberId) || other.nextMemberId == nextMemberId)&&(identical(other.tookOver, tookOver) || other.tookOver == tookOver)&&(identical(other.nameReset, nameReset) || other.nameReset == nameReset));
}


@override
int get hashCode {
    return Object.hash(runtimeType,inviteExpiresAt,nextMemberId,tookOver,nameReset);
}

@override
String toString() {
    return 'GroupRunning(inviteExpiresAt: $inviteExpiresAt, nextMemberId: $nextMemberId, tookOver: $tookOver, nameReset: $nameReset)';
}


}

/// @nodoc
abstract mixin class _$GroupRunningCopyWith<$Res> implements $GroupRunningCopyWith<$Res> {
  factory _$GroupRunningCopyWith(_GroupRunning value, $Res Function(_GroupRunning) _then) = __$GroupRunningCopyWithImpl;
@override @useResult
$Res call({
 DateTime? inviteExpiresAt, String? nextMemberId, bool tookOver, bool nameReset
});




}
/// @nodoc
class __$GroupRunningCopyWithImpl<$Res>
    implements _$GroupRunningCopyWith<$Res> {
  __$GroupRunningCopyWithImpl(this._self, this._then);

  final _GroupRunning _self;
  final $Res Function(_GroupRunning) _then;

/// Create a copy of GroupRunning
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? inviteExpiresAt = freezed,Object? nextMemberId = freezed,Object? tookOver = null,Object? nameReset = null,}) {
  return _then(_GroupRunning(
inviteExpiresAt: freezed == inviteExpiresAt ? _self.inviteExpiresAt : inviteExpiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,nextMemberId: freezed == nextMemberId ? _self.nextMemberId : nextMemberId // ignore: cast_nullable_to_non_nullable
as String?,tookOver: null == tookOver ? _self.tookOver : tookOver // ignore: cast_nullable_to_non_nullable
as bool,nameReset: null == nameReset ? _self.nameReset : nameReset // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$FriendGroup {

/// Its random ID.
 String get id;/// Its name.
 String get name;/// Whether the person asking runs it.
 bool get youRunIt;/// How many months without opening Steady takes someone out.
 int get inactiveMonths;/// Everyone in it, longest-standing first.
 List<GroupMember> get members;/// Only when [youRunIt].
 GroupRunning? get running;
/// Create a copy of FriendGroup
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FriendGroupCopyWith<FriendGroup> get copyWith => _$FriendGroupCopyWithImpl<FriendGroup>(this as FriendGroup, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as FriendGroup;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FriendGroup&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.youRunIt, _this.youRunIt) || other.youRunIt == _this.youRunIt)&&(identical(other.inactiveMonths, _this.inactiveMonths) || other.inactiveMonths == _this.inactiveMonths)&&const DeepCollectionEquality().equals(other.members, _this.members)&&(identical(other.running, _this.running) || other.running == _this.running));
}


@override
int get hashCode {
  final _this = this as FriendGroup;
  return Object.hash(runtimeType,_this.id,_this.name,_this.youRunIt,_this.inactiveMonths,const DeepCollectionEquality().hash(_this.members),_this.running);
}

@override
String toString() {
  final _this = this as FriendGroup;
  return 'FriendGroup(id: ${_this.id}, name: ${_this.name}, youRunIt: ${_this.youRunIt}, inactiveMonths: ${_this.inactiveMonths}, members: ${_this.members}, running: ${_this.running})';
}


}

/// @nodoc
abstract mixin class $FriendGroupCopyWith<$Res>  {
  factory $FriendGroupCopyWith(FriendGroup value, $Res Function(FriendGroup) _then) = _$FriendGroupCopyWithImpl;
@useResult
$Res call({
 String id, String name, bool youRunIt, int inactiveMonths, List<GroupMember> members, GroupRunning? running
});


$GroupRunningCopyWith<$Res>? get running;

}
/// @nodoc
class _$FriendGroupCopyWithImpl<$Res>
    implements $FriendGroupCopyWith<$Res> {
  _$FriendGroupCopyWithImpl(this._self, this._then);

  final FriendGroup _self;
  final $Res Function(FriendGroup) _then;

/// Create a copy of FriendGroup
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? youRunIt = null,Object? inactiveMonths = null,Object? members = null,Object? running = freezed,}) {
  return _then(FriendGroup(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,youRunIt: null == youRunIt ? _self.youRunIt : youRunIt // ignore: cast_nullable_to_non_nullable
as bool,inactiveMonths: null == inactiveMonths ? _self.inactiveMonths : inactiveMonths // ignore: cast_nullable_to_non_nullable
as int,members: null == members ? _self.members : members // ignore: cast_nullable_to_non_nullable
as List<GroupMember>,running: freezed == running ? _self.running : running // ignore: cast_nullable_to_non_nullable
as GroupRunning?,
  ));
}
/// Create a copy of FriendGroup
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GroupRunningCopyWith<$Res>? get running {
    if (_self.running == null) {
    return null;
  }

  return $GroupRunningCopyWith<$Res>(_self.running!, (value) {
    return _then(_self.copyWith(running: value));
  });
}
}


/// Adds pattern-matching-related methods to [FriendGroup].
extension FriendGroupPatterns on FriendGroup {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FriendGroup value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FriendGroup() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FriendGroup value)  $default,){
final _that = this;
switch (_that) {
case _FriendGroup():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FriendGroup value)?  $default,){
final _that = this;
switch (_that) {
case _FriendGroup() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  bool youRunIt,  int inactiveMonths,  List<GroupMember> members,  GroupRunning? running)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FriendGroup() when $default != null:
return $default(_that.id,_that.name,_that.youRunIt,_that.inactiveMonths,_that.members,_that.running);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  bool youRunIt,  int inactiveMonths,  List<GroupMember> members,  GroupRunning? running)  $default,) {final _that = this;
switch (_that) {
case _FriendGroup():
return $default(_that.id,_that.name,_that.youRunIt,_that.inactiveMonths,_that.members,_that.running);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  bool youRunIt,  int inactiveMonths,  List<GroupMember> members,  GroupRunning? running)?  $default,) {final _that = this;
switch (_that) {
case _FriendGroup() when $default != null:
return $default(_that.id,_that.name,_that.youRunIt,_that.inactiveMonths,_that.members,_that.running);case _:
  return null;

}
}

}

/// @nodoc


class _FriendGroup implements FriendGroup {
  const _FriendGroup({required this.id, required this.name, required this.youRunIt, required this.inactiveMonths, required  List<GroupMember> members, this.running}): _members = members;
  

/// Its random ID.
@override final  String id;
/// Its name.
@override final  String name;
/// Whether the person asking runs it.
@override final  bool youRunIt;
/// How many months without opening Steady takes someone out.
@override final  int inactiveMonths;
/// Everyone in it, longest-standing first.
 final  List<GroupMember> _members;
/// Everyone in it, longest-standing first.
@override List<GroupMember> get members {
  if (_members is EqualUnmodifiableListView) return _members;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_members);
}

/// Only when [youRunIt].
@override final  GroupRunning? running;

/// Create a copy of FriendGroup
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FriendGroupCopyWith<_FriendGroup> get copyWith => __$FriendGroupCopyWithImpl<_FriendGroup>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FriendGroup&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.youRunIt, youRunIt) || other.youRunIt == youRunIt)&&(identical(other.inactiveMonths, inactiveMonths) || other.inactiveMonths == inactiveMonths)&&const DeepCollectionEquality().equals(other.members, _members)&&(identical(other.running, running) || other.running == running));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,youRunIt,inactiveMonths,const DeepCollectionEquality().hash(_members),running);
}

@override
String toString() {
    return 'FriendGroup(id: $id, name: $name, youRunIt: $youRunIt, inactiveMonths: $inactiveMonths, members: $members, running: $running)';
}


}

/// @nodoc
abstract mixin class _$FriendGroupCopyWith<$Res> implements $FriendGroupCopyWith<$Res> {
  factory _$FriendGroupCopyWith(_FriendGroup value, $Res Function(_FriendGroup) _then) = __$FriendGroupCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, bool youRunIt, int inactiveMonths, List<GroupMember> members, GroupRunning? running
});


@override $GroupRunningCopyWith<$Res>? get running;

}
/// @nodoc
class __$FriendGroupCopyWithImpl<$Res>
    implements _$FriendGroupCopyWith<$Res> {
  __$FriendGroupCopyWithImpl(this._self, this._then);

  final _FriendGroup _self;
  final $Res Function(_FriendGroup) _then;

/// Create a copy of FriendGroup
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? youRunIt = null,Object? inactiveMonths = null,Object? members = null,Object? running = freezed,}) {
  return _then(_FriendGroup(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,youRunIt: null == youRunIt ? _self.youRunIt : youRunIt // ignore: cast_nullable_to_non_nullable
as bool,inactiveMonths: null == inactiveMonths ? _self.inactiveMonths : inactiveMonths // ignore: cast_nullable_to_non_nullable
as int,members: null == members ? _self._members : members // ignore: cast_nullable_to_non_nullable
as List<GroupMember>,running: freezed == running ? _self.running : running // ignore: cast_nullable_to_non_nullable
as GroupRunning?,
  ));
}

/// Create a copy of FriendGroup
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GroupRunningCopyWith<$Res>? get running {
    if (_self.running == null) {
    return null;
  }

  return $GroupRunningCopyWith<$Res>(_self.running!, (value) {
    return _then(_self.copyWith(running: value));
  });
}
}

/// @nodoc
mixin _$LeftGroup {

/// The group's random ID.
 String get id;/// Its name.
 String get name;/// How many months away took them out.
 int get inactiveMonths;
/// Create a copy of LeftGroup
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LeftGroupCopyWith<LeftGroup> get copyWith => _$LeftGroupCopyWithImpl<LeftGroup>(this as LeftGroup, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as LeftGroup;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LeftGroup&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.inactiveMonths, _this.inactiveMonths) || other.inactiveMonths == _this.inactiveMonths));
}


@override
int get hashCode {
  final _this = this as LeftGroup;
  return Object.hash(runtimeType,_this.id,_this.name,_this.inactiveMonths);
}

@override
String toString() {
  final _this = this as LeftGroup;
  return 'LeftGroup(id: ${_this.id}, name: ${_this.name}, inactiveMonths: ${_this.inactiveMonths})';
}


}

/// @nodoc
abstract mixin class $LeftGroupCopyWith<$Res>  {
  factory $LeftGroupCopyWith(LeftGroup value, $Res Function(LeftGroup) _then) = _$LeftGroupCopyWithImpl;
@useResult
$Res call({
 String id, String name, int inactiveMonths
});




}
/// @nodoc
class _$LeftGroupCopyWithImpl<$Res>
    implements $LeftGroupCopyWith<$Res> {
  _$LeftGroupCopyWithImpl(this._self, this._then);

  final LeftGroup _self;
  final $Res Function(LeftGroup) _then;

/// Create a copy of LeftGroup
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? inactiveMonths = null,}) {
  return _then(LeftGroup(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,inactiveMonths: null == inactiveMonths ? _self.inactiveMonths : inactiveMonths // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [LeftGroup].
extension LeftGroupPatterns on LeftGroup {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LeftGroup value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LeftGroup() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LeftGroup value)  $default,){
final _that = this;
switch (_that) {
case _LeftGroup():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LeftGroup value)?  $default,){
final _that = this;
switch (_that) {
case _LeftGroup() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  int inactiveMonths)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LeftGroup() when $default != null:
return $default(_that.id,_that.name,_that.inactiveMonths);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  int inactiveMonths)  $default,) {final _that = this;
switch (_that) {
case _LeftGroup():
return $default(_that.id,_that.name,_that.inactiveMonths);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  int inactiveMonths)?  $default,) {final _that = this;
switch (_that) {
case _LeftGroup() when $default != null:
return $default(_that.id,_that.name,_that.inactiveMonths);case _:
  return null;

}
}

}

/// @nodoc


class _LeftGroup implements LeftGroup {
  const _LeftGroup({required this.id, required this.name, required this.inactiveMonths});
  

/// The group's random ID.
@override final  String id;
/// Its name.
@override final  String name;
/// How many months away took them out.
@override final  int inactiveMonths;

/// Create a copy of LeftGroup
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LeftGroupCopyWith<_LeftGroup> get copyWith => __$LeftGroupCopyWithImpl<_LeftGroup>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LeftGroup&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.inactiveMonths, inactiveMonths) || other.inactiveMonths == inactiveMonths));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,inactiveMonths);
}

@override
String toString() {
    return 'LeftGroup(id: $id, name: $name, inactiveMonths: $inactiveMonths)';
}


}

/// @nodoc
abstract mixin class _$LeftGroupCopyWith<$Res> implements $LeftGroupCopyWith<$Res> {
  factory _$LeftGroupCopyWith(_LeftGroup value, $Res Function(_LeftGroup) _then) = __$LeftGroupCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, int inactiveMonths
});




}
/// @nodoc
class __$LeftGroupCopyWithImpl<$Res>
    implements _$LeftGroupCopyWith<$Res> {
  __$LeftGroupCopyWithImpl(this._self, this._then);

  final _LeftGroup _self;
  final $Res Function(_LeftGroup) _then;

/// Create a copy of LeftGroup
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? inactiveMonths = null,}) {
  return _then(_LeftGroup(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,inactiveMonths: null == inactiveMonths ? _self.inactiveMonths : inactiveMonths // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$MyGroups {

/// Their groups, the first they joined first.
 List<FriendGroup> get groups;/// How many groups a person can be in, as the server said it; `null`
/// when it wasn't asked (no member yet). Never a number of the app's own.
 int? get groupLimit;/// Their own member ID, or `null` when they have none.
 String? get memberId;/// Whether their own name was changed to "Friend" after a report. A new
/// name ends it.
 bool get nameReset;/// Groups they were taken out of for being away, until they've been told.
/// Never one they left, or were removed from by someone.
 List<LeftGroup> get leftGroups;/// The day they first used Groups, in UTC, which their stickers count
/// from (#474); `null` with no member, or when the server didn't say.
 DateTime? get memberSince;
/// Create a copy of MyGroups
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MyGroupsCopyWith<MyGroups> get copyWith => _$MyGroupsCopyWithImpl<MyGroups>(this as MyGroups, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MyGroups;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MyGroups&&const DeepCollectionEquality().equals(other.groups, _this.groups)&&(identical(other.groupLimit, _this.groupLimit) || other.groupLimit == _this.groupLimit)&&(identical(other.memberId, _this.memberId) || other.memberId == _this.memberId)&&(identical(other.nameReset, _this.nameReset) || other.nameReset == _this.nameReset)&&const DeepCollectionEquality().equals(other.leftGroups, _this.leftGroups)&&(identical(other.memberSince, _this.memberSince) || other.memberSince == _this.memberSince));
}


@override
int get hashCode {
  final _this = this as MyGroups;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.groups),_this.groupLimit,_this.memberId,_this.nameReset,const DeepCollectionEquality().hash(_this.leftGroups),_this.memberSince);
}

@override
String toString() {
  final _this = this as MyGroups;
  return 'MyGroups(groups: ${_this.groups}, groupLimit: ${_this.groupLimit}, memberId: ${_this.memberId}, nameReset: ${_this.nameReset}, leftGroups: ${_this.leftGroups}, memberSince: ${_this.memberSince})';
}


}

/// @nodoc
abstract mixin class $MyGroupsCopyWith<$Res>  {
  factory $MyGroupsCopyWith(MyGroups value, $Res Function(MyGroups) _then) = _$MyGroupsCopyWithImpl;
@useResult
$Res call({
 List<FriendGroup> groups, int? groupLimit, String? memberId, bool nameReset, List<LeftGroup> leftGroups, DateTime? memberSince
});




}
/// @nodoc
class _$MyGroupsCopyWithImpl<$Res>
    implements $MyGroupsCopyWith<$Res> {
  _$MyGroupsCopyWithImpl(this._self, this._then);

  final MyGroups _self;
  final $Res Function(MyGroups) _then;

/// Create a copy of MyGroups
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? groups = null,Object? groupLimit = freezed,Object? memberId = freezed,Object? nameReset = null,Object? leftGroups = null,Object? memberSince = freezed,}) {
  return _then(MyGroups(
groups: null == groups ? _self.groups : groups // ignore: cast_nullable_to_non_nullable
as List<FriendGroup>,groupLimit: freezed == groupLimit ? _self.groupLimit : groupLimit // ignore: cast_nullable_to_non_nullable
as int?,memberId: freezed == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String?,nameReset: null == nameReset ? _self.nameReset : nameReset // ignore: cast_nullable_to_non_nullable
as bool,leftGroups: null == leftGroups ? _self.leftGroups : leftGroups // ignore: cast_nullable_to_non_nullable
as List<LeftGroup>,memberSince: freezed == memberSince ? _self.memberSince : memberSince // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [MyGroups].
extension MyGroupsPatterns on MyGroups {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MyGroups value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MyGroups() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MyGroups value)  $default,){
final _that = this;
switch (_that) {
case _MyGroups():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MyGroups value)?  $default,){
final _that = this;
switch (_that) {
case _MyGroups() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<FriendGroup> groups,  int? groupLimit,  String? memberId,  bool nameReset,  List<LeftGroup> leftGroups,  DateTime? memberSince)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MyGroups() when $default != null:
return $default(_that.groups,_that.groupLimit,_that.memberId,_that.nameReset,_that.leftGroups,_that.memberSince);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<FriendGroup> groups,  int? groupLimit,  String? memberId,  bool nameReset,  List<LeftGroup> leftGroups,  DateTime? memberSince)  $default,) {final _that = this;
switch (_that) {
case _MyGroups():
return $default(_that.groups,_that.groupLimit,_that.memberId,_that.nameReset,_that.leftGroups,_that.memberSince);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<FriendGroup> groups,  int? groupLimit,  String? memberId,  bool nameReset,  List<LeftGroup> leftGroups,  DateTime? memberSince)?  $default,) {final _that = this;
switch (_that) {
case _MyGroups() when $default != null:
return $default(_that.groups,_that.groupLimit,_that.memberId,_that.nameReset,_that.leftGroups,_that.memberSince);case _:
  return null;

}
}

}

/// @nodoc


class _MyGroups extends MyGroups {
  const _MyGroups({ List<FriendGroup> groups = const <FriendGroup>[], this.groupLimit, this.memberId, this.nameReset = false,  List<LeftGroup> leftGroups = const <LeftGroup>[], this.memberSince}): _groups = groups,_leftGroups = leftGroups,super._();
  

/// Their groups, the first they joined first.
 final  List<FriendGroup> _groups;
/// Their groups, the first they joined first.
@override@JsonKey() List<FriendGroup> get groups {
  if (_groups is EqualUnmodifiableListView) return _groups;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_groups);
}

/// How many groups a person can be in, as the server said it; `null`
/// when it wasn't asked (no member yet). Never a number of the app's own.
@override final  int? groupLimit;
/// Their own member ID, or `null` when they have none.
@override final  String? memberId;
/// Whether their own name was changed to "Friend" after a report. A new
/// name ends it.
@override@JsonKey() final  bool nameReset;
/// Groups they were taken out of for being away, until they've been told.
/// Never one they left, or were removed from by someone.
 final  List<LeftGroup> _leftGroups;
/// Groups they were taken out of for being away, until they've been told.
/// Never one they left, or were removed from by someone.
@override@JsonKey() List<LeftGroup> get leftGroups {
  if (_leftGroups is EqualUnmodifiableListView) return _leftGroups;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_leftGroups);
}

/// The day they first used Groups, in UTC, which their stickers count
/// from (#474); `null` with no member, or when the server didn't say.
@override final  DateTime? memberSince;

/// Create a copy of MyGroups
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MyGroupsCopyWith<_MyGroups> get copyWith => __$MyGroupsCopyWithImpl<_MyGroups>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MyGroups&&const DeepCollectionEquality().equals(other.groups, _groups)&&(identical(other.groupLimit, groupLimit) || other.groupLimit == groupLimit)&&(identical(other.memberId, memberId) || other.memberId == memberId)&&(identical(other.nameReset, nameReset) || other.nameReset == nameReset)&&const DeepCollectionEquality().equals(other.leftGroups, _leftGroups)&&(identical(other.memberSince, memberSince) || other.memberSince == memberSince));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_groups),groupLimit,memberId,nameReset,const DeepCollectionEquality().hash(_leftGroups),memberSince);
}

@override
String toString() {
    return 'MyGroups(groups: $groups, groupLimit: $groupLimit, memberId: $memberId, nameReset: $nameReset, leftGroups: $leftGroups, memberSince: $memberSince)';
}


}

/// @nodoc
abstract mixin class _$MyGroupsCopyWith<$Res> implements $MyGroupsCopyWith<$Res> {
  factory _$MyGroupsCopyWith(_MyGroups value, $Res Function(_MyGroups) _then) = __$MyGroupsCopyWithImpl;
@override @useResult
$Res call({
 List<FriendGroup> groups, int? groupLimit, String? memberId, bool nameReset, List<LeftGroup> leftGroups, DateTime? memberSince
});




}
/// @nodoc
class __$MyGroupsCopyWithImpl<$Res>
    implements _$MyGroupsCopyWith<$Res> {
  __$MyGroupsCopyWithImpl(this._self, this._then);

  final _MyGroups _self;
  final $Res Function(_MyGroups) _then;

/// Create a copy of MyGroups
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? groups = null,Object? groupLimit = freezed,Object? memberId = freezed,Object? nameReset = null,Object? leftGroups = null,Object? memberSince = freezed,}) {
  return _then(_MyGroups(
groups: null == groups ? _self._groups : groups // ignore: cast_nullable_to_non_nullable
as List<FriendGroup>,groupLimit: freezed == groupLimit ? _self.groupLimit : groupLimit // ignore: cast_nullable_to_non_nullable
as int?,memberId: freezed == memberId ? _self.memberId : memberId // ignore: cast_nullable_to_non_nullable
as String?,nameReset: null == nameReset ? _self.nameReset : nameReset // ignore: cast_nullable_to_non_nullable
as bool,leftGroups: null == leftGroups ? _self._leftGroups : leftGroups // ignore: cast_nullable_to_non_nullable
as List<LeftGroup>,memberSince: freezed == memberSince ? _self.memberSince : memberSince // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
