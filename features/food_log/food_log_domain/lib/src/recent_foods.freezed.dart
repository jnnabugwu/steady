// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'recent_foods.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RecentFood {

/// The entry's name. Entries without one (added by hand with only
/// calories) aren't recent foods: there'd be nothing to tell them apart.
 String get name;/// The latest entry's calories.
 int get kcal;/// When it was last eaten.
 DateTime get lastLoggedAt;/// The entry's amount, or `null`.
 String? get amount;/// The latest entry's protein in grams, or `null`.
 double? get proteinGrams;/// The latest entry's carbohydrates in grams, or `null`.
 double? get carbsGrams;/// The latest entry's fat in grams, or `null`.
 double? get fatGrams;/// Whether the latest entry's numbers came from an estimate.
 bool get estimated;
/// Create a copy of RecentFood
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RecentFoodCopyWith<RecentFood> get copyWith => _$RecentFoodCopyWithImpl<RecentFood>(this as RecentFood, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RecentFood;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RecentFood&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.kcal, _this.kcal) || other.kcal == _this.kcal)&&(identical(other.lastLoggedAt, _this.lastLoggedAt) || other.lastLoggedAt == _this.lastLoggedAt)&&(identical(other.amount, _this.amount) || other.amount == _this.amount)&&(identical(other.proteinGrams, _this.proteinGrams) || other.proteinGrams == _this.proteinGrams)&&(identical(other.carbsGrams, _this.carbsGrams) || other.carbsGrams == _this.carbsGrams)&&(identical(other.fatGrams, _this.fatGrams) || other.fatGrams == _this.fatGrams)&&(identical(other.estimated, _this.estimated) || other.estimated == _this.estimated));
}


@override
int get hashCode {
  final _this = this as RecentFood;
  return Object.hash(runtimeType,_this.name,_this.kcal,_this.lastLoggedAt,_this.amount,_this.proteinGrams,_this.carbsGrams,_this.fatGrams,_this.estimated);
}

@override
String toString() {
  final _this = this as RecentFood;
  return 'RecentFood(name: ${_this.name}, kcal: ${_this.kcal}, lastLoggedAt: ${_this.lastLoggedAt}, amount: ${_this.amount}, proteinGrams: ${_this.proteinGrams}, carbsGrams: ${_this.carbsGrams}, fatGrams: ${_this.fatGrams}, estimated: ${_this.estimated})';
}


}

/// @nodoc
abstract mixin class $RecentFoodCopyWith<$Res>  {
  factory $RecentFoodCopyWith(RecentFood value, $Res Function(RecentFood) _then) = _$RecentFoodCopyWithImpl;
@useResult
$Res call({
 String name, int kcal, DateTime lastLoggedAt, String? amount, double? proteinGrams, double? carbsGrams, double? fatGrams, bool estimated
});




}
/// @nodoc
class _$RecentFoodCopyWithImpl<$Res>
    implements $RecentFoodCopyWith<$Res> {
  _$RecentFoodCopyWithImpl(this._self, this._then);

  final RecentFood _self;
  final $Res Function(RecentFood) _then;

/// Create a copy of RecentFood
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? kcal = null,Object? lastLoggedAt = null,Object? amount = freezed,Object? proteinGrams = freezed,Object? carbsGrams = freezed,Object? fatGrams = freezed,Object? estimated = null,}) {
  return _then(RecentFood(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kcal: null == kcal ? _self.kcal : kcal // ignore: cast_nullable_to_non_nullable
as int,lastLoggedAt: null == lastLoggedAt ? _self.lastLoggedAt : lastLoggedAt // ignore: cast_nullable_to_non_nullable
as DateTime,amount: freezed == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String?,proteinGrams: freezed == proteinGrams ? _self.proteinGrams : proteinGrams // ignore: cast_nullable_to_non_nullable
as double?,carbsGrams: freezed == carbsGrams ? _self.carbsGrams : carbsGrams // ignore: cast_nullable_to_non_nullable
as double?,fatGrams: freezed == fatGrams ? _self.fatGrams : fatGrams // ignore: cast_nullable_to_non_nullable
as double?,estimated: null == estimated ? _self.estimated : estimated // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [RecentFood].
extension RecentFoodPatterns on RecentFood {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RecentFood value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RecentFood() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RecentFood value)  $default,){
final _that = this;
switch (_that) {
case _RecentFood():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RecentFood value)?  $default,){
final _that = this;
switch (_that) {
case _RecentFood() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  int kcal,  DateTime lastLoggedAt,  String? amount,  double? proteinGrams,  double? carbsGrams,  double? fatGrams,  bool estimated)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RecentFood() when $default != null:
return $default(_that.name,_that.kcal,_that.lastLoggedAt,_that.amount,_that.proteinGrams,_that.carbsGrams,_that.fatGrams,_that.estimated);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  int kcal,  DateTime lastLoggedAt,  String? amount,  double? proteinGrams,  double? carbsGrams,  double? fatGrams,  bool estimated)  $default,) {final _that = this;
switch (_that) {
case _RecentFood():
return $default(_that.name,_that.kcal,_that.lastLoggedAt,_that.amount,_that.proteinGrams,_that.carbsGrams,_that.fatGrams,_that.estimated);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  int kcal,  DateTime lastLoggedAt,  String? amount,  double? proteinGrams,  double? carbsGrams,  double? fatGrams,  bool estimated)?  $default,) {final _that = this;
switch (_that) {
case _RecentFood() when $default != null:
return $default(_that.name,_that.kcal,_that.lastLoggedAt,_that.amount,_that.proteinGrams,_that.carbsGrams,_that.fatGrams,_that.estimated);case _:
  return null;

}
}

}

/// @nodoc


class _RecentFood extends RecentFood {
  const _RecentFood({required this.name, required this.kcal, required this.lastLoggedAt, this.amount, this.proteinGrams, this.carbsGrams, this.fatGrams, this.estimated = false}): super._();
  

/// The entry's name. Entries without one (added by hand with only
/// calories) aren't recent foods: there'd be nothing to tell them apart.
@override final  String name;
/// The latest entry's calories.
@override final  int kcal;
/// When it was last eaten.
@override final  DateTime lastLoggedAt;
/// The entry's amount, or `null`.
@override final  String? amount;
/// The latest entry's protein in grams, or `null`.
@override final  double? proteinGrams;
/// The latest entry's carbohydrates in grams, or `null`.
@override final  double? carbsGrams;
/// The latest entry's fat in grams, or `null`.
@override final  double? fatGrams;
/// Whether the latest entry's numbers came from an estimate.
@override@JsonKey() final  bool estimated;

/// Create a copy of RecentFood
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RecentFoodCopyWith<_RecentFood> get copyWith => __$RecentFoodCopyWithImpl<_RecentFood>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RecentFood&&(identical(other.name, name) || other.name == name)&&(identical(other.kcal, kcal) || other.kcal == kcal)&&(identical(other.lastLoggedAt, lastLoggedAt) || other.lastLoggedAt == lastLoggedAt)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.proteinGrams, proteinGrams) || other.proteinGrams == proteinGrams)&&(identical(other.carbsGrams, carbsGrams) || other.carbsGrams == carbsGrams)&&(identical(other.fatGrams, fatGrams) || other.fatGrams == fatGrams)&&(identical(other.estimated, estimated) || other.estimated == estimated));
}


@override
int get hashCode {
    return Object.hash(runtimeType,name,kcal,lastLoggedAt,amount,proteinGrams,carbsGrams,fatGrams,estimated);
}

@override
String toString() {
    return 'RecentFood(name: $name, kcal: $kcal, lastLoggedAt: $lastLoggedAt, amount: $amount, proteinGrams: $proteinGrams, carbsGrams: $carbsGrams, fatGrams: $fatGrams, estimated: $estimated)';
}


}

/// @nodoc
abstract mixin class _$RecentFoodCopyWith<$Res> implements $RecentFoodCopyWith<$Res> {
  factory _$RecentFoodCopyWith(_RecentFood value, $Res Function(_RecentFood) _then) = __$RecentFoodCopyWithImpl;
@override @useResult
$Res call({
 String name, int kcal, DateTime lastLoggedAt, String? amount, double? proteinGrams, double? carbsGrams, double? fatGrams, bool estimated
});




}
/// @nodoc
class __$RecentFoodCopyWithImpl<$Res>
    implements _$RecentFoodCopyWith<$Res> {
  __$RecentFoodCopyWithImpl(this._self, this._then);

  final _RecentFood _self;
  final $Res Function(_RecentFood) _then;

/// Create a copy of RecentFood
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? kcal = null,Object? lastLoggedAt = null,Object? amount = freezed,Object? proteinGrams = freezed,Object? carbsGrams = freezed,Object? fatGrams = freezed,Object? estimated = null,}) {
  return _then(_RecentFood(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kcal: null == kcal ? _self.kcal : kcal // ignore: cast_nullable_to_non_nullable
as int,lastLoggedAt: null == lastLoggedAt ? _self.lastLoggedAt : lastLoggedAt // ignore: cast_nullable_to_non_nullable
as DateTime,amount: freezed == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String?,proteinGrams: freezed == proteinGrams ? _self.proteinGrams : proteinGrams // ignore: cast_nullable_to_non_nullable
as double?,carbsGrams: freezed == carbsGrams ? _self.carbsGrams : carbsGrams // ignore: cast_nullable_to_non_nullable
as double?,fatGrams: freezed == fatGrams ? _self.fatGrams : fatGrams // ignore: cast_nullable_to_non_nullable
as double?,estimated: null == estimated ? _self.estimated : estimated // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$RecentMeal {

/// The meal's id when it was logged (`Meal.id`, `SteadyMealTemplateId`).
 String get templateId;/// The meal's name when it was logged: a copy.
 String get name;/// When it was last eaten.
 DateTime get lastLoggedAt;/// The items of the latest logging, in the order they were saved.
 List<FoodItemDraft> get items;
/// Create a copy of RecentMeal
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RecentMealCopyWith<RecentMeal> get copyWith => _$RecentMealCopyWithImpl<RecentMeal>(this as RecentMeal, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RecentMeal;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RecentMeal&&(identical(other.templateId, _this.templateId) || other.templateId == _this.templateId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.lastLoggedAt, _this.lastLoggedAt) || other.lastLoggedAt == _this.lastLoggedAt)&&const DeepCollectionEquality().equals(other.items, _this.items));
}


@override
int get hashCode {
  final _this = this as RecentMeal;
  return Object.hash(runtimeType,_this.templateId,_this.name,_this.lastLoggedAt,const DeepCollectionEquality().hash(_this.items));
}

@override
String toString() {
  final _this = this as RecentMeal;
  return 'RecentMeal(templateId: ${_this.templateId}, name: ${_this.name}, lastLoggedAt: ${_this.lastLoggedAt}, items: ${_this.items})';
}


}

/// @nodoc
abstract mixin class $RecentMealCopyWith<$Res>  {
  factory $RecentMealCopyWith(RecentMeal value, $Res Function(RecentMeal) _then) = _$RecentMealCopyWithImpl;
@useResult
$Res call({
 String templateId, String name, DateTime lastLoggedAt, List<FoodItemDraft> items
});




}
/// @nodoc
class _$RecentMealCopyWithImpl<$Res>
    implements $RecentMealCopyWith<$Res> {
  _$RecentMealCopyWithImpl(this._self, this._then);

  final RecentMeal _self;
  final $Res Function(RecentMeal) _then;

/// Create a copy of RecentMeal
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? templateId = null,Object? name = null,Object? lastLoggedAt = null,Object? items = null,}) {
  return _then(RecentMeal(
templateId: null == templateId ? _self.templateId : templateId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,lastLoggedAt: null == lastLoggedAt ? _self.lastLoggedAt : lastLoggedAt // ignore: cast_nullable_to_non_nullable
as DateTime,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<FoodItemDraft>,
  ));
}

}


/// Adds pattern-matching-related methods to [RecentMeal].
extension RecentMealPatterns on RecentMeal {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RecentMeal value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RecentMeal() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RecentMeal value)  $default,){
final _that = this;
switch (_that) {
case _RecentMeal():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RecentMeal value)?  $default,){
final _that = this;
switch (_that) {
case _RecentMeal() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String templateId,  String name,  DateTime lastLoggedAt,  List<FoodItemDraft> items)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RecentMeal() when $default != null:
return $default(_that.templateId,_that.name,_that.lastLoggedAt,_that.items);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String templateId,  String name,  DateTime lastLoggedAt,  List<FoodItemDraft> items)  $default,) {final _that = this;
switch (_that) {
case _RecentMeal():
return $default(_that.templateId,_that.name,_that.lastLoggedAt,_that.items);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String templateId,  String name,  DateTime lastLoggedAt,  List<FoodItemDraft> items)?  $default,) {final _that = this;
switch (_that) {
case _RecentMeal() when $default != null:
return $default(_that.templateId,_that.name,_that.lastLoggedAt,_that.items);case _:
  return null;

}
}

}

/// @nodoc


class _RecentMeal extends RecentMeal {
  const _RecentMeal({required this.templateId, required this.name, required this.lastLoggedAt, required  List<FoodItemDraft> items}): _items = items,super._();
  

/// The meal's id when it was logged (`Meal.id`, `SteadyMealTemplateId`).
@override final  String templateId;
/// The meal's name when it was logged: a copy.
@override final  String name;
/// When it was last eaten.
@override final  DateTime lastLoggedAt;
/// The items of the latest logging, in the order they were saved.
 final  List<FoodItemDraft> _items;
/// The items of the latest logging, in the order they were saved.
@override List<FoodItemDraft> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}


/// Create a copy of RecentMeal
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RecentMealCopyWith<_RecentMeal> get copyWith => __$RecentMealCopyWithImpl<_RecentMeal>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RecentMeal&&(identical(other.templateId, templateId) || other.templateId == templateId)&&(identical(other.name, name) || other.name == name)&&(identical(other.lastLoggedAt, lastLoggedAt) || other.lastLoggedAt == lastLoggedAt)&&const DeepCollectionEquality().equals(other.items, _items));
}


@override
int get hashCode {
    return Object.hash(runtimeType,templateId,name,lastLoggedAt,const DeepCollectionEquality().hash(_items));
}

@override
String toString() {
    return 'RecentMeal(templateId: $templateId, name: $name, lastLoggedAt: $lastLoggedAt, items: $items)';
}


}

/// @nodoc
abstract mixin class _$RecentMealCopyWith<$Res> implements $RecentMealCopyWith<$Res> {
  factory _$RecentMealCopyWith(_RecentMeal value, $Res Function(_RecentMeal) _then) = __$RecentMealCopyWithImpl;
@override @useResult
$Res call({
 String templateId, String name, DateTime lastLoggedAt, List<FoodItemDraft> items
});




}
/// @nodoc
class __$RecentMealCopyWithImpl<$Res>
    implements _$RecentMealCopyWith<$Res> {
  __$RecentMealCopyWithImpl(this._self, this._then);

  final _RecentMeal _self;
  final $Res Function(_RecentMeal) _then;

/// Create a copy of RecentMeal
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? templateId = null,Object? name = null,Object? lastLoggedAt = null,Object? items = null,}) {
  return _then(_RecentMeal(
templateId: null == templateId ? _self.templateId : templateId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,lastLoggedAt: null == lastLoggedAt ? _self.lastLoggedAt : lastLoggedAt // ignore: cast_nullable_to_non_nullable
as DateTime,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<FoodItemDraft>,
  ));
}


}

// dart format on
