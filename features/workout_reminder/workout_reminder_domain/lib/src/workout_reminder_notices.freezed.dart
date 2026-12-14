// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'workout_reminder_notices.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$WorkoutReminderItem {

 String get id; String get name; int get timesPerWeek; List<int> get days; Map<DateTime, int> get doneByDay;
/// Create a copy of WorkoutReminderItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkoutReminderItemCopyWith<WorkoutReminderItem> get copyWith => _$WorkoutReminderItemCopyWithImpl<WorkoutReminderItem>(this as WorkoutReminderItem, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WorkoutReminderItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkoutReminderItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.timesPerWeek, _this.timesPerWeek) || other.timesPerWeek == _this.timesPerWeek)&&const DeepCollectionEquality().equals(other.days, _this.days)&&const DeepCollectionEquality().equals(other.doneByDay, _this.doneByDay));
}


@override
int get hashCode {
  final _this = this as WorkoutReminderItem;
  return Object.hash(runtimeType,_this.id,_this.name,_this.timesPerWeek,const DeepCollectionEquality().hash(_this.days),const DeepCollectionEquality().hash(_this.doneByDay));
}

@override
String toString() {
  final _this = this as WorkoutReminderItem;
  return 'WorkoutReminderItem(id: ${_this.id}, name: ${_this.name}, timesPerWeek: ${_this.timesPerWeek}, days: ${_this.days}, doneByDay: ${_this.doneByDay})';
}


}

/// @nodoc
abstract mixin class $WorkoutReminderItemCopyWith<$Res>  {
  factory $WorkoutReminderItemCopyWith(WorkoutReminderItem value, $Res Function(WorkoutReminderItem) _then) = _$WorkoutReminderItemCopyWithImpl;
@useResult
$Res call({
 String id, String name, int timesPerWeek, List<int> days, Map<DateTime, int> doneByDay
});




}
/// @nodoc
class _$WorkoutReminderItemCopyWithImpl<$Res>
    implements $WorkoutReminderItemCopyWith<$Res> {
  _$WorkoutReminderItemCopyWithImpl(this._self, this._then);

  final WorkoutReminderItem _self;
  final $Res Function(WorkoutReminderItem) _then;

/// Create a copy of WorkoutReminderItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? timesPerWeek = null,Object? days = null,Object? doneByDay = null,}) {
  return _then(WorkoutReminderItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,timesPerWeek: null == timesPerWeek ? _self.timesPerWeek : timesPerWeek // ignore: cast_nullable_to_non_nullable
as int,days: null == days ? _self.days : days // ignore: cast_nullable_to_non_nullable
as List<int>,doneByDay: null == doneByDay ? _self.doneByDay : doneByDay // ignore: cast_nullable_to_non_nullable
as Map<DateTime, int>,
  ));
}

}


/// Adds pattern-matching-related methods to [WorkoutReminderItem].
extension WorkoutReminderItemPatterns on WorkoutReminderItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WorkoutReminderItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WorkoutReminderItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WorkoutReminderItem value)  $default,){
final _that = this;
switch (_that) {
case _WorkoutReminderItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WorkoutReminderItem value)?  $default,){
final _that = this;
switch (_that) {
case _WorkoutReminderItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  int timesPerWeek,  List<int> days,  Map<DateTime, int> doneByDay)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WorkoutReminderItem() when $default != null:
return $default(_that.id,_that.name,_that.timesPerWeek,_that.days,_that.doneByDay);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  int timesPerWeek,  List<int> days,  Map<DateTime, int> doneByDay)  $default,) {final _that = this;
switch (_that) {
case _WorkoutReminderItem():
return $default(_that.id,_that.name,_that.timesPerWeek,_that.days,_that.doneByDay);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  int timesPerWeek,  List<int> days,  Map<DateTime, int> doneByDay)?  $default,) {final _that = this;
switch (_that) {
case _WorkoutReminderItem() when $default != null:
return $default(_that.id,_that.name,_that.timesPerWeek,_that.days,_that.doneByDay);case _:
  return null;

}
}

}

/// @nodoc


class _WorkoutReminderItem extends WorkoutReminderItem {
  const _WorkoutReminderItem({required this.id, required this.name, required this.timesPerWeek,  List<int> days = const <int>[],  Map<DateTime, int> doneByDay = const <DateTime, int>{}}): _days = days,_doneByDay = doneByDay,super._();
  

@override final  String id;
@override final  String name;
@override final  int timesPerWeek;
 final  List<int> _days;
@override@JsonKey() List<int> get days {
  if (_days is EqualUnmodifiableListView) return _days;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_days);
}

 final  Map<DateTime, int> _doneByDay;
@override@JsonKey() Map<DateTime, int> get doneByDay {
  if (_doneByDay is EqualUnmodifiableMapView) return _doneByDay;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_doneByDay);
}


/// Create a copy of WorkoutReminderItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WorkoutReminderItemCopyWith<_WorkoutReminderItem> get copyWith => __$WorkoutReminderItemCopyWithImpl<_WorkoutReminderItem>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkoutReminderItem&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.timesPerWeek, timesPerWeek) || other.timesPerWeek == timesPerWeek)&&const DeepCollectionEquality().equals(other.days, _days)&&const DeepCollectionEquality().equals(other.doneByDay, _doneByDay));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,timesPerWeek,const DeepCollectionEquality().hash(_days),const DeepCollectionEquality().hash(_doneByDay));
}

@override
String toString() {
    return 'WorkoutReminderItem(id: $id, name: $name, timesPerWeek: $timesPerWeek, days: $days, doneByDay: $doneByDay)';
}


}

/// @nodoc
abstract mixin class _$WorkoutReminderItemCopyWith<$Res> implements $WorkoutReminderItemCopyWith<$Res> {
  factory _$WorkoutReminderItemCopyWith(_WorkoutReminderItem value, $Res Function(_WorkoutReminderItem) _then) = __$WorkoutReminderItemCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, int timesPerWeek, List<int> days, Map<DateTime, int> doneByDay
});




}
/// @nodoc
class __$WorkoutReminderItemCopyWithImpl<$Res>
    implements _$WorkoutReminderItemCopyWith<$Res> {
  __$WorkoutReminderItemCopyWithImpl(this._self, this._then);

  final _WorkoutReminderItem _self;
  final $Res Function(_WorkoutReminderItem) _then;

/// Create a copy of WorkoutReminderItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? timesPerWeek = null,Object? days = null,Object? doneByDay = null,}) {
  return _then(_WorkoutReminderItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,timesPerWeek: null == timesPerWeek ? _self.timesPerWeek : timesPerWeek // ignore: cast_nullable_to_non_nullable
as int,days: null == days ? _self._days : days // ignore: cast_nullable_to_non_nullable
as List<int>,doneByDay: null == doneByDay ? _self._doneByDay : doneByDay // ignore: cast_nullable_to_non_nullable
as Map<DateTime, int>,
  ));
}


}

/// @nodoc
mixin _$WorkoutReminderNotice {

 WorkoutReminderKind get kind; DateTime get at; String get title; String get body; List<String> get planItemIds;
/// Create a copy of WorkoutReminderNotice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WorkoutReminderNoticeCopyWith<WorkoutReminderNotice> get copyWith => _$WorkoutReminderNoticeCopyWithImpl<WorkoutReminderNotice>(this as WorkoutReminderNotice, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as WorkoutReminderNotice;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WorkoutReminderNotice&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.at, _this.at) || other.at == _this.at)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.body, _this.body) || other.body == _this.body)&&const DeepCollectionEquality().equals(other.planItemIds, _this.planItemIds));
}


@override
int get hashCode {
  final _this = this as WorkoutReminderNotice;
  return Object.hash(runtimeType,_this.kind,_this.at,_this.title,_this.body,const DeepCollectionEquality().hash(_this.planItemIds));
}

@override
String toString() {
  final _this = this as WorkoutReminderNotice;
  return 'WorkoutReminderNotice(kind: ${_this.kind}, at: ${_this.at}, title: ${_this.title}, body: ${_this.body}, planItemIds: ${_this.planItemIds})';
}


}

/// @nodoc
abstract mixin class $WorkoutReminderNoticeCopyWith<$Res>  {
  factory $WorkoutReminderNoticeCopyWith(WorkoutReminderNotice value, $Res Function(WorkoutReminderNotice) _then) = _$WorkoutReminderNoticeCopyWithImpl;
@useResult
$Res call({
 WorkoutReminderKind kind, DateTime at, String title, String body, List<String> planItemIds
});




}
/// @nodoc
class _$WorkoutReminderNoticeCopyWithImpl<$Res>
    implements $WorkoutReminderNoticeCopyWith<$Res> {
  _$WorkoutReminderNoticeCopyWithImpl(this._self, this._then);

  final WorkoutReminderNotice _self;
  final $Res Function(WorkoutReminderNotice) _then;

/// Create a copy of WorkoutReminderNotice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? at = null,Object? title = null,Object? body = null,Object? planItemIds = null,}) {
  return _then(WorkoutReminderNotice(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as WorkoutReminderKind,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,planItemIds: null == planItemIds ? _self.planItemIds : planItemIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [WorkoutReminderNotice].
extension WorkoutReminderNoticePatterns on WorkoutReminderNotice {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WorkoutReminderNotice value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WorkoutReminderNotice() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WorkoutReminderNotice value)  $default,){
final _that = this;
switch (_that) {
case _WorkoutReminderNotice():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WorkoutReminderNotice value)?  $default,){
final _that = this;
switch (_that) {
case _WorkoutReminderNotice() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( WorkoutReminderKind kind,  DateTime at,  String title,  String body,  List<String> planItemIds)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WorkoutReminderNotice() when $default != null:
return $default(_that.kind,_that.at,_that.title,_that.body,_that.planItemIds);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( WorkoutReminderKind kind,  DateTime at,  String title,  String body,  List<String> planItemIds)  $default,) {final _that = this;
switch (_that) {
case _WorkoutReminderNotice():
return $default(_that.kind,_that.at,_that.title,_that.body,_that.planItemIds);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( WorkoutReminderKind kind,  DateTime at,  String title,  String body,  List<String> planItemIds)?  $default,) {final _that = this;
switch (_that) {
case _WorkoutReminderNotice() when $default != null:
return $default(_that.kind,_that.at,_that.title,_that.body,_that.planItemIds);case _:
  return null;

}
}

}

/// @nodoc


class _WorkoutReminderNotice extends WorkoutReminderNotice {
  const _WorkoutReminderNotice({required this.kind, required this.at, required this.title, required this.body, required  List<String> planItemIds}): _planItemIds = planItemIds,super._();
  

@override final  WorkoutReminderKind kind;
@override final  DateTime at;
@override final  String title;
@override final  String body;
 final  List<String> _planItemIds;
@override List<String> get planItemIds {
  if (_planItemIds is EqualUnmodifiableListView) return _planItemIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_planItemIds);
}


/// Create a copy of WorkoutReminderNotice
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WorkoutReminderNoticeCopyWith<_WorkoutReminderNotice> get copyWith => __$WorkoutReminderNoticeCopyWithImpl<_WorkoutReminderNotice>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _WorkoutReminderNotice&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.at, at) || other.at == at)&&(identical(other.title, title) || other.title == title)&&(identical(other.body, body) || other.body == body)&&const DeepCollectionEquality().equals(other.planItemIds, _planItemIds));
}


@override
int get hashCode {
    return Object.hash(runtimeType,kind,at,title,body,const DeepCollectionEquality().hash(_planItemIds));
}

@override
String toString() {
    return 'WorkoutReminderNotice(kind: $kind, at: $at, title: $title, body: $body, planItemIds: $planItemIds)';
}


}

/// @nodoc
abstract mixin class _$WorkoutReminderNoticeCopyWith<$Res> implements $WorkoutReminderNoticeCopyWith<$Res> {
  factory _$WorkoutReminderNoticeCopyWith(_WorkoutReminderNotice value, $Res Function(_WorkoutReminderNotice) _then) = __$WorkoutReminderNoticeCopyWithImpl;
@override @useResult
$Res call({
 WorkoutReminderKind kind, DateTime at, String title, String body, List<String> planItemIds
});




}
/// @nodoc
class __$WorkoutReminderNoticeCopyWithImpl<$Res>
    implements _$WorkoutReminderNoticeCopyWith<$Res> {
  __$WorkoutReminderNoticeCopyWithImpl(this._self, this._then);

  final _WorkoutReminderNotice _self;
  final $Res Function(_WorkoutReminderNotice) _then;

/// Create a copy of WorkoutReminderNotice
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? at = null,Object? title = null,Object? body = null,Object? planItemIds = null,}) {
  return _then(_WorkoutReminderNotice(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as WorkoutReminderKind,at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as DateTime,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,planItemIds: null == planItemIds ? _self._planItemIds : planItemIds // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

// dart format on
