// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'group_invite.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$GroupInvite {

/// The group it opens.
 String get groupId;/// The code as the server made it, like `K7QM4XRD`.
 String get code;/// When it stops working.
 DateTime get expiresAt;
/// Create a copy of GroupInvite
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GroupInviteCopyWith<GroupInvite> get copyWith => _$GroupInviteCopyWithImpl<GroupInvite>(this as GroupInvite, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GroupInvite;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GroupInvite&&(identical(other.groupId, _this.groupId) || other.groupId == _this.groupId)&&(identical(other.code, _this.code) || other.code == _this.code)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt));
}


@override
int get hashCode {
  final _this = this as GroupInvite;
  return Object.hash(runtimeType,_this.groupId,_this.code,_this.expiresAt);
}

@override
String toString() {
  final _this = this as GroupInvite;
  return 'GroupInvite(groupId: ${_this.groupId}, code: ${_this.code}, expiresAt: ${_this.expiresAt})';
}


}

/// @nodoc
abstract mixin class $GroupInviteCopyWith<$Res>  {
  factory $GroupInviteCopyWith(GroupInvite value, $Res Function(GroupInvite) _then) = _$GroupInviteCopyWithImpl;
@useResult
$Res call({
 String groupId, String code, DateTime expiresAt
});




}
/// @nodoc
class _$GroupInviteCopyWithImpl<$Res>
    implements $GroupInviteCopyWith<$Res> {
  _$GroupInviteCopyWithImpl(this._self, this._then);

  final GroupInvite _self;
  final $Res Function(GroupInvite) _then;

/// Create a copy of GroupInvite
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? groupId = null,Object? code = null,Object? expiresAt = null,}) {
  return _then(GroupInvite(
groupId: null == groupId ? _self.groupId : groupId // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [GroupInvite].
extension GroupInvitePatterns on GroupInvite {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GroupInvite value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GroupInvite() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GroupInvite value)  $default,){
final _that = this;
switch (_that) {
case _GroupInvite():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GroupInvite value)?  $default,){
final _that = this;
switch (_that) {
case _GroupInvite() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String groupId,  String code,  DateTime expiresAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GroupInvite() when $default != null:
return $default(_that.groupId,_that.code,_that.expiresAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String groupId,  String code,  DateTime expiresAt)  $default,) {final _that = this;
switch (_that) {
case _GroupInvite():
return $default(_that.groupId,_that.code,_that.expiresAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String groupId,  String code,  DateTime expiresAt)?  $default,) {final _that = this;
switch (_that) {
case _GroupInvite() when $default != null:
return $default(_that.groupId,_that.code,_that.expiresAt);case _:
  return null;

}
}

}

/// @nodoc


class _GroupInvite extends GroupInvite {
  const _GroupInvite({required this.groupId, required this.code, required this.expiresAt}): super._();
  

/// The group it opens.
@override final  String groupId;
/// The code as the server made it, like `K7QM4XRD`.
@override final  String code;
/// When it stops working.
@override final  DateTime expiresAt;

/// Create a copy of GroupInvite
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GroupInviteCopyWith<_GroupInvite> get copyWith => __$GroupInviteCopyWithImpl<_GroupInvite>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GroupInvite&&(identical(other.groupId, groupId) || other.groupId == groupId)&&(identical(other.code, code) || other.code == code)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,groupId,code,expiresAt);
}

@override
String toString() {
    return 'GroupInvite(groupId: $groupId, code: $code, expiresAt: $expiresAt)';
}


}

/// @nodoc
abstract mixin class _$GroupInviteCopyWith<$Res> implements $GroupInviteCopyWith<$Res> {
  factory _$GroupInviteCopyWith(_GroupInvite value, $Res Function(_GroupInvite) _then) = __$GroupInviteCopyWithImpl;
@override @useResult
$Res call({
 String groupId, String code, DateTime expiresAt
});




}
/// @nodoc
class __$GroupInviteCopyWithImpl<$Res>
    implements _$GroupInviteCopyWith<$Res> {
  __$GroupInviteCopyWithImpl(this._self, this._then);

  final _GroupInvite _self;
  final $Res Function(_GroupInvite) _then;

/// Create a copy of GroupInvite
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? groupId = null,Object? code = null,Object? expiresAt = null,}) {
  return _then(_GroupInvite(
groupId: null == groupId ? _self.groupId : groupId // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
