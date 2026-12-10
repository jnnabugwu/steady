// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'speech_event.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SpeechEvent {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SpeechEvent);
}


@override
int get hashCode => runtimeType.hashCode;



}

/// @nodoc
class $SpeechEventCopyWith<$Res>  {
$SpeechEventCopyWith(SpeechEvent _, $Res Function(SpeechEvent) __);
}


/// Adds pattern-matching-related methods to [SpeechEvent].
extension SpeechEventPatterns on SpeechEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( SpeechTranscript value)?  transcript,TResult Function( SpeechLevel value)?  level,TResult Function( SpeechFinished value)?  finished,TResult Function( SpeechFailed value)?  failed,required TResult orElse(),}){
final _that = this;
switch (_that) {
case SpeechTranscript() when transcript != null:
return transcript(_that);case SpeechLevel() when level != null:
return level(_that);case SpeechFinished() when finished != null:
return finished(_that);case SpeechFailed() when failed != null:
return failed(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( SpeechTranscript value)  transcript,required TResult Function( SpeechLevel value)  level,required TResult Function( SpeechFinished value)  finished,required TResult Function( SpeechFailed value)  failed,}){
final _that = this;
switch (_that) {
case SpeechTranscript():
return transcript(_that);case SpeechLevel():
return level(_that);case SpeechFinished():
return finished(_that);case SpeechFailed():
return failed(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( SpeechTranscript value)?  transcript,TResult? Function( SpeechLevel value)?  level,TResult? Function( SpeechFinished value)?  finished,TResult? Function( SpeechFailed value)?  failed,}){
final _that = this;
switch (_that) {
case SpeechTranscript() when transcript != null:
return transcript(_that);case SpeechLevel() when level != null:
return level(_that);case SpeechFinished() when finished != null:
return finished(_that);case SpeechFailed() when failed != null:
return failed(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( String text)?  transcript,TResult Function( double level)?  level,TResult Function( String text,  SpeechStopReason reason)?  finished,TResult Function( SpeechFailure failure,  String text)?  failed,required TResult orElse(),}) {final _that = this;
switch (_that) {
case SpeechTranscript() when transcript != null:
return transcript(_that.text);case SpeechLevel() when level != null:
return level(_that.level);case SpeechFinished() when finished != null:
return finished(_that.text,_that.reason);case SpeechFailed() when failed != null:
return failed(_that.failure,_that.text);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( String text)  transcript,required TResult Function( double level)  level,required TResult Function( String text,  SpeechStopReason reason)  finished,required TResult Function( SpeechFailure failure,  String text)  failed,}) {final _that = this;
switch (_that) {
case SpeechTranscript():
return transcript(_that.text);case SpeechLevel():
return level(_that.level);case SpeechFinished():
return finished(_that.text,_that.reason);case SpeechFailed():
return failed(_that.failure,_that.text);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( String text)?  transcript,TResult? Function( double level)?  level,TResult? Function( String text,  SpeechStopReason reason)?  finished,TResult? Function( SpeechFailure failure,  String text)?  failed,}) {final _that = this;
switch (_that) {
case SpeechTranscript() when transcript != null:
return transcript(_that.text);case SpeechLevel() when level != null:
return level(_that.level);case SpeechFinished() when finished != null:
return finished(_that.text,_that.reason);case SpeechFailed() when failed != null:
return failed(_that.failure,_that.text);case _:
  return null;

}
}

}

/// @nodoc


class SpeechTranscript extends SpeechEvent {
  const SpeechTranscript(this.text): super._();
  

 final  String text;

/// Create a copy of SpeechEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SpeechTranscriptCopyWith<SpeechTranscript> get copyWith => _$SpeechTranscriptCopyWithImpl<SpeechTranscript>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SpeechTranscript&&(identical(other.text, text) || other.text == text));
}


@override
int get hashCode {
    return Object.hash(runtimeType,text);
}



}

/// @nodoc
abstract mixin class $SpeechTranscriptCopyWith<$Res> implements $SpeechEventCopyWith<$Res> {
  factory $SpeechTranscriptCopyWith(SpeechTranscript value, $Res Function(SpeechTranscript) _then) = _$SpeechTranscriptCopyWithImpl;
@useResult
$Res call({
 String text
});




}
/// @nodoc
class _$SpeechTranscriptCopyWithImpl<$Res>
    implements $SpeechTranscriptCopyWith<$Res> {
  _$SpeechTranscriptCopyWithImpl(this._self, this._then);

  final SpeechTranscript _self;
  final $Res Function(SpeechTranscript) _then;

/// Create a copy of SpeechEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? text = null,}) {
  return _then(SpeechTranscript(
null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class SpeechLevel extends SpeechEvent {
  const SpeechLevel(this.level): super._();
  

 final  double level;

/// Create a copy of SpeechEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SpeechLevelCopyWith<SpeechLevel> get copyWith => _$SpeechLevelCopyWithImpl<SpeechLevel>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SpeechLevel&&(identical(other.level, level) || other.level == level));
}


@override
int get hashCode {
    return Object.hash(runtimeType,level);
}



}

/// @nodoc
abstract mixin class $SpeechLevelCopyWith<$Res> implements $SpeechEventCopyWith<$Res> {
  factory $SpeechLevelCopyWith(SpeechLevel value, $Res Function(SpeechLevel) _then) = _$SpeechLevelCopyWithImpl;
@useResult
$Res call({
 double level
});




}
/// @nodoc
class _$SpeechLevelCopyWithImpl<$Res>
    implements $SpeechLevelCopyWith<$Res> {
  _$SpeechLevelCopyWithImpl(this._self, this._then);

  final SpeechLevel _self;
  final $Res Function(SpeechLevel) _then;

/// Create a copy of SpeechEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? level = null,}) {
  return _then(SpeechLevel(
null == level ? _self.level : level // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

/// @nodoc


class SpeechFinished extends SpeechEvent {
  const SpeechFinished(this.text, this.reason): super._();
  

 final  String text;
 final  SpeechStopReason reason;

/// Create a copy of SpeechEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SpeechFinishedCopyWith<SpeechFinished> get copyWith => _$SpeechFinishedCopyWithImpl<SpeechFinished>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SpeechFinished&&(identical(other.text, text) || other.text == text)&&(identical(other.reason, reason) || other.reason == reason));
}


@override
int get hashCode {
    return Object.hash(runtimeType,text,reason);
}



}

/// @nodoc
abstract mixin class $SpeechFinishedCopyWith<$Res> implements $SpeechEventCopyWith<$Res> {
  factory $SpeechFinishedCopyWith(SpeechFinished value, $Res Function(SpeechFinished) _then) = _$SpeechFinishedCopyWithImpl;
@useResult
$Res call({
 String text, SpeechStopReason reason
});




}
/// @nodoc
class _$SpeechFinishedCopyWithImpl<$Res>
    implements $SpeechFinishedCopyWith<$Res> {
  _$SpeechFinishedCopyWithImpl(this._self, this._then);

  final SpeechFinished _self;
  final $Res Function(SpeechFinished) _then;

/// Create a copy of SpeechEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? text = null,Object? reason = null,}) {
  return _then(SpeechFinished(
null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as SpeechStopReason,
  ));
}


}

/// @nodoc


class SpeechFailed extends SpeechEvent {
  const SpeechFailed(this.failure, this.text): super._();
  

 final  SpeechFailure failure;
 final  String text;

/// Create a copy of SpeechEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SpeechFailedCopyWith<SpeechFailed> get copyWith => _$SpeechFailedCopyWithImpl<SpeechFailed>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SpeechFailed&&(identical(other.failure, failure) || other.failure == failure)&&(identical(other.text, text) || other.text == text));
}


@override
int get hashCode {
    return Object.hash(runtimeType,failure,text);
}



}

/// @nodoc
abstract mixin class $SpeechFailedCopyWith<$Res> implements $SpeechEventCopyWith<$Res> {
  factory $SpeechFailedCopyWith(SpeechFailed value, $Res Function(SpeechFailed) _then) = _$SpeechFailedCopyWithImpl;
@useResult
$Res call({
 SpeechFailure failure, String text
});




}
/// @nodoc
class _$SpeechFailedCopyWithImpl<$Res>
    implements $SpeechFailedCopyWith<$Res> {
  _$SpeechFailedCopyWithImpl(this._self, this._then);

  final SpeechFailed _self;
  final $Res Function(SpeechFailed) _then;

/// Create a copy of SpeechEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? failure = null,Object? text = null,}) {
  return _then(SpeechFailed(
null == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as SpeechFailure,null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
