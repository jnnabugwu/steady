// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'unlocked_stickers.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$UnlockedStickers {

/// Oldest first.
 List<WaveSticker> get unlocked;/// Those among [unlocked] they haven't been shown yet.
 List<WaveSticker> get toShow;
/// Create a copy of UnlockedStickers
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UnlockedStickersCopyWith<UnlockedStickers> get copyWith => _$UnlockedStickersCopyWithImpl<UnlockedStickers>(this as UnlockedStickers, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as UnlockedStickers;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UnlockedStickers&&const DeepCollectionEquality().equals(other.unlocked, _this.unlocked)&&const DeepCollectionEquality().equals(other.toShow, _this.toShow));
}


@override
int get hashCode {
  final _this = this as UnlockedStickers;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.unlocked),const DeepCollectionEquality().hash(_this.toShow));
}

@override
String toString() {
  final _this = this as UnlockedStickers;
  return 'UnlockedStickers(unlocked: ${_this.unlocked}, toShow: ${_this.toShow})';
}


}

/// @nodoc
abstract mixin class $UnlockedStickersCopyWith<$Res>  {
  factory $UnlockedStickersCopyWith(UnlockedStickers value, $Res Function(UnlockedStickers) _then) = _$UnlockedStickersCopyWithImpl;
@useResult
$Res call({
 List<WaveSticker> unlocked, List<WaveSticker> toShow
});




}
/// @nodoc
class _$UnlockedStickersCopyWithImpl<$Res>
    implements $UnlockedStickersCopyWith<$Res> {
  _$UnlockedStickersCopyWithImpl(this._self, this._then);

  final UnlockedStickers _self;
  final $Res Function(UnlockedStickers) _then;

/// Create a copy of UnlockedStickers
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? unlocked = null,Object? toShow = null,}) {
  return _then(UnlockedStickers(
unlocked: null == unlocked ? _self.unlocked : unlocked // ignore: cast_nullable_to_non_nullable
as List<WaveSticker>,toShow: null == toShow ? _self.toShow : toShow // ignore: cast_nullable_to_non_nullable
as List<WaveSticker>,
  ));
}

}


/// Adds pattern-matching-related methods to [UnlockedStickers].
extension UnlockedStickersPatterns on UnlockedStickers {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UnlockedStickers value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UnlockedStickers() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UnlockedStickers value)  $default,){
final _that = this;
switch (_that) {
case _UnlockedStickers():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UnlockedStickers value)?  $default,){
final _that = this;
switch (_that) {
case _UnlockedStickers() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<WaveSticker> unlocked,  List<WaveSticker> toShow)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UnlockedStickers() when $default != null:
return $default(_that.unlocked,_that.toShow);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<WaveSticker> unlocked,  List<WaveSticker> toShow)  $default,) {final _that = this;
switch (_that) {
case _UnlockedStickers():
return $default(_that.unlocked,_that.toShow);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<WaveSticker> unlocked,  List<WaveSticker> toShow)?  $default,) {final _that = this;
switch (_that) {
case _UnlockedStickers() when $default != null:
return $default(_that.unlocked,_that.toShow);case _:
  return null;

}
}

}

/// @nodoc


class _UnlockedStickers extends UnlockedStickers {
  const _UnlockedStickers({ List<WaveSticker> unlocked = const <WaveSticker>[],  List<WaveSticker> toShow = const <WaveSticker>[]}): _unlocked = unlocked,_toShow = toShow,super._();
  

/// Oldest first.
 final  List<WaveSticker> _unlocked;
/// Oldest first.
@override@JsonKey() List<WaveSticker> get unlocked {
  if (_unlocked is EqualUnmodifiableListView) return _unlocked;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_unlocked);
}

/// Those among [unlocked] they haven't been shown yet.
 final  List<WaveSticker> _toShow;
/// Those among [unlocked] they haven't been shown yet.
@override@JsonKey() List<WaveSticker> get toShow {
  if (_toShow is EqualUnmodifiableListView) return _toShow;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_toShow);
}


/// Create a copy of UnlockedStickers
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UnlockedStickersCopyWith<_UnlockedStickers> get copyWith => __$UnlockedStickersCopyWithImpl<_UnlockedStickers>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UnlockedStickers&&const DeepCollectionEquality().equals(other.unlocked, _unlocked)&&const DeepCollectionEquality().equals(other.toShow, _toShow));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_unlocked),const DeepCollectionEquality().hash(_toShow));
}

@override
String toString() {
    return 'UnlockedStickers(unlocked: $unlocked, toShow: $toShow)';
}


}

/// @nodoc
abstract mixin class _$UnlockedStickersCopyWith<$Res> implements $UnlockedStickersCopyWith<$Res> {
  factory _$UnlockedStickersCopyWith(_UnlockedStickers value, $Res Function(_UnlockedStickers) _then) = __$UnlockedStickersCopyWithImpl;
@override @useResult
$Res call({
 List<WaveSticker> unlocked, List<WaveSticker> toShow
});




}
/// @nodoc
class __$UnlockedStickersCopyWithImpl<$Res>
    implements _$UnlockedStickersCopyWith<$Res> {
  __$UnlockedStickersCopyWithImpl(this._self, this._then);

  final _UnlockedStickers _self;
  final $Res Function(_UnlockedStickers) _then;

/// Create a copy of UnlockedStickers
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? unlocked = null,Object? toShow = null,}) {
  return _then(_UnlockedStickers(
unlocked: null == unlocked ? _self._unlocked : unlocked // ignore: cast_nullable_to_non_nullable
as List<WaveSticker>,toShow: null == toShow ? _self._toShow : toShow // ignore: cast_nullable_to_non_nullable
as List<WaveSticker>,
  ));
}


}

// dart format on
