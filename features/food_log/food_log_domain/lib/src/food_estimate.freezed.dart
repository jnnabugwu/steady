// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'food_estimate.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$EstimatedItem {

/// The food, in a few words ("Scrambled eggs"). Never blank.
 String get name;/// Calories, 0 to 5,000. Zero is possible (black coffee, water); it's
/// shown, but Health takes at least 1 per entry, so the review screen
/// leaves it out of the save ("No calories, so it isn't saved.")
/// unless the person types a number. Never rounded up.
 int get kcal;/// How sure the estimate is.
 EstimateConfidence get confidence;/// How much, in everyday measures ("2 large"), or `null` when the
/// estimate gave none.
 String? get amount;/// Protein in grams, 0 to 1,000, or `null` when the estimate gave none
/// (or gave one out of range, which is dropped rather than guessed).
 int? get proteinGrams;/// Carbohydrates in grams, like [proteinGrams].
 int? get carbsGrams;/// Fat in grams, like [proteinGrams].
 int? get fatGrams;
/// Create a copy of EstimatedItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EstimatedItemCopyWith<EstimatedItem> get copyWith => _$EstimatedItemCopyWithImpl<EstimatedItem>(this as EstimatedItem, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as EstimatedItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EstimatedItem&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.kcal, _this.kcal) || other.kcal == _this.kcal)&&(identical(other.confidence, _this.confidence) || other.confidence == _this.confidence)&&(identical(other.amount, _this.amount) || other.amount == _this.amount)&&(identical(other.proteinGrams, _this.proteinGrams) || other.proteinGrams == _this.proteinGrams)&&(identical(other.carbsGrams, _this.carbsGrams) || other.carbsGrams == _this.carbsGrams)&&(identical(other.fatGrams, _this.fatGrams) || other.fatGrams == _this.fatGrams));
}


@override
int get hashCode {
  final _this = this as EstimatedItem;
  return Object.hash(runtimeType,_this.name,_this.kcal,_this.confidence,_this.amount,_this.proteinGrams,_this.carbsGrams,_this.fatGrams);
}

@override
String toString() {
  final _this = this as EstimatedItem;
  return 'EstimatedItem(name: ${_this.name}, kcal: ${_this.kcal}, confidence: ${_this.confidence}, amount: ${_this.amount}, proteinGrams: ${_this.proteinGrams}, carbsGrams: ${_this.carbsGrams}, fatGrams: ${_this.fatGrams})';
}


}

/// @nodoc
abstract mixin class $EstimatedItemCopyWith<$Res>  {
  factory $EstimatedItemCopyWith(EstimatedItem value, $Res Function(EstimatedItem) _then) = _$EstimatedItemCopyWithImpl;
@useResult
$Res call({
 String name, int kcal, EstimateConfidence confidence, String? amount, int? proteinGrams, int? carbsGrams, int? fatGrams
});




}
/// @nodoc
class _$EstimatedItemCopyWithImpl<$Res>
    implements $EstimatedItemCopyWith<$Res> {
  _$EstimatedItemCopyWithImpl(this._self, this._then);

  final EstimatedItem _self;
  final $Res Function(EstimatedItem) _then;

/// Create a copy of EstimatedItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? kcal = null,Object? confidence = null,Object? amount = freezed,Object? proteinGrams = freezed,Object? carbsGrams = freezed,Object? fatGrams = freezed,}) {
  return _then(EstimatedItem(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kcal: null == kcal ? _self.kcal : kcal // ignore: cast_nullable_to_non_nullable
as int,confidence: null == confidence ? _self.confidence : confidence // ignore: cast_nullable_to_non_nullable
as EstimateConfidence,amount: freezed == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String?,proteinGrams: freezed == proteinGrams ? _self.proteinGrams : proteinGrams // ignore: cast_nullable_to_non_nullable
as int?,carbsGrams: freezed == carbsGrams ? _self.carbsGrams : carbsGrams // ignore: cast_nullable_to_non_nullable
as int?,fatGrams: freezed == fatGrams ? _self.fatGrams : fatGrams // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [EstimatedItem].
extension EstimatedItemPatterns on EstimatedItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EstimatedItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EstimatedItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EstimatedItem value)  $default,){
final _that = this;
switch (_that) {
case _EstimatedItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EstimatedItem value)?  $default,){
final _that = this;
switch (_that) {
case _EstimatedItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  int kcal,  EstimateConfidence confidence,  String? amount,  int? proteinGrams,  int? carbsGrams,  int? fatGrams)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EstimatedItem() when $default != null:
return $default(_that.name,_that.kcal,_that.confidence,_that.amount,_that.proteinGrams,_that.carbsGrams,_that.fatGrams);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  int kcal,  EstimateConfidence confidence,  String? amount,  int? proteinGrams,  int? carbsGrams,  int? fatGrams)  $default,) {final _that = this;
switch (_that) {
case _EstimatedItem():
return $default(_that.name,_that.kcal,_that.confidence,_that.amount,_that.proteinGrams,_that.carbsGrams,_that.fatGrams);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  int kcal,  EstimateConfidence confidence,  String? amount,  int? proteinGrams,  int? carbsGrams,  int? fatGrams)?  $default,) {final _that = this;
switch (_that) {
case _EstimatedItem() when $default != null:
return $default(_that.name,_that.kcal,_that.confidence,_that.amount,_that.proteinGrams,_that.carbsGrams,_that.fatGrams);case _:
  return null;

}
}

}

/// @nodoc


class _EstimatedItem extends EstimatedItem {
  const _EstimatedItem({required this.name, required this.kcal, required this.confidence, this.amount, this.proteinGrams, this.carbsGrams, this.fatGrams}): super._();
  

/// The food, in a few words ("Scrambled eggs"). Never blank.
@override final  String name;
/// Calories, 0 to 5,000. Zero is possible (black coffee, water); it's
/// shown, but Health takes at least 1 per entry, so the review screen
/// leaves it out of the save ("No calories, so it isn't saved.")
/// unless the person types a number. Never rounded up.
@override final  int kcal;
/// How sure the estimate is.
@override final  EstimateConfidence confidence;
/// How much, in everyday measures ("2 large"), or `null` when the
/// estimate gave none.
@override final  String? amount;
/// Protein in grams, 0 to 1,000, or `null` when the estimate gave none
/// (or gave one out of range, which is dropped rather than guessed).
@override final  int? proteinGrams;
/// Carbohydrates in grams, like [proteinGrams].
@override final  int? carbsGrams;
/// Fat in grams, like [proteinGrams].
@override final  int? fatGrams;

/// Create a copy of EstimatedItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EstimatedItemCopyWith<_EstimatedItem> get copyWith => __$EstimatedItemCopyWithImpl<_EstimatedItem>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _EstimatedItem&&(identical(other.name, name) || other.name == name)&&(identical(other.kcal, kcal) || other.kcal == kcal)&&(identical(other.confidence, confidence) || other.confidence == confidence)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.proteinGrams, proteinGrams) || other.proteinGrams == proteinGrams)&&(identical(other.carbsGrams, carbsGrams) || other.carbsGrams == carbsGrams)&&(identical(other.fatGrams, fatGrams) || other.fatGrams == fatGrams));
}


@override
int get hashCode {
    return Object.hash(runtimeType,name,kcal,confidence,amount,proteinGrams,carbsGrams,fatGrams);
}

@override
String toString() {
    return 'EstimatedItem(name: $name, kcal: $kcal, confidence: $confidence, amount: $amount, proteinGrams: $proteinGrams, carbsGrams: $carbsGrams, fatGrams: $fatGrams)';
}


}

/// @nodoc
abstract mixin class _$EstimatedItemCopyWith<$Res> implements $EstimatedItemCopyWith<$Res> {
  factory _$EstimatedItemCopyWith(_EstimatedItem value, $Res Function(_EstimatedItem) _then) = __$EstimatedItemCopyWithImpl;
@override @useResult
$Res call({
 String name, int kcal, EstimateConfidence confidence, String? amount, int? proteinGrams, int? carbsGrams, int? fatGrams
});




}
/// @nodoc
class __$EstimatedItemCopyWithImpl<$Res>
    implements _$EstimatedItemCopyWith<$Res> {
  __$EstimatedItemCopyWithImpl(this._self, this._then);

  final _EstimatedItem _self;
  final $Res Function(_EstimatedItem) _then;

/// Create a copy of EstimatedItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? kcal = null,Object? confidence = null,Object? amount = freezed,Object? proteinGrams = freezed,Object? carbsGrams = freezed,Object? fatGrams = freezed,}) {
  return _then(_EstimatedItem(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,kcal: null == kcal ? _self.kcal : kcal // ignore: cast_nullable_to_non_nullable
as int,confidence: null == confidence ? _self.confidence : confidence // ignore: cast_nullable_to_non_nullable
as EstimateConfidence,amount: freezed == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String?,proteinGrams: freezed == proteinGrams ? _self.proteinGrams : proteinGrams // ignore: cast_nullable_to_non_nullable
as int?,carbsGrams: freezed == carbsGrams ? _self.carbsGrams : carbsGrams // ignore: cast_nullable_to_non_nullable
as int?,fatGrams: freezed == fatGrams ? _self.fatGrams : fatGrams // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

/// @nodoc
mixin _$FoodEstimate {

/// One per food or drink, in the order the estimate gave them. Empty
/// when [notFood].
 List<EstimatedItem> get items;/// Whether there was nothing to log.
 bool get notFood;
/// Create a copy of FoodEstimate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FoodEstimateCopyWith<FoodEstimate> get copyWith => _$FoodEstimateCopyWithImpl<FoodEstimate>(this as FoodEstimate, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as FoodEstimate;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FoodEstimate&&const DeepCollectionEquality().equals(other.items, _this.items)&&(identical(other.notFood, _this.notFood) || other.notFood == _this.notFood));
}


@override
int get hashCode {
  final _this = this as FoodEstimate;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.items),_this.notFood);
}

@override
String toString() {
  final _this = this as FoodEstimate;
  return 'FoodEstimate(items: ${_this.items}, notFood: ${_this.notFood})';
}


}

/// @nodoc
abstract mixin class $FoodEstimateCopyWith<$Res>  {
  factory $FoodEstimateCopyWith(FoodEstimate value, $Res Function(FoodEstimate) _then) = _$FoodEstimateCopyWithImpl;
@useResult
$Res call({
 List<EstimatedItem> items, bool notFood
});




}
/// @nodoc
class _$FoodEstimateCopyWithImpl<$Res>
    implements $FoodEstimateCopyWith<$Res> {
  _$FoodEstimateCopyWithImpl(this._self, this._then);

  final FoodEstimate _self;
  final $Res Function(FoodEstimate) _then;

/// Create a copy of FoodEstimate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? items = null,Object? notFood = null,}) {
  return _then(FoodEstimate(
items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<EstimatedItem>,notFood: null == notFood ? _self.notFood : notFood // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [FoodEstimate].
extension FoodEstimatePatterns on FoodEstimate {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FoodEstimate value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FoodEstimate() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FoodEstimate value)  $default,){
final _that = this;
switch (_that) {
case _FoodEstimate():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FoodEstimate value)?  $default,){
final _that = this;
switch (_that) {
case _FoodEstimate() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<EstimatedItem> items,  bool notFood)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FoodEstimate() when $default != null:
return $default(_that.items,_that.notFood);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<EstimatedItem> items,  bool notFood)  $default,) {final _that = this;
switch (_that) {
case _FoodEstimate():
return $default(_that.items,_that.notFood);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<EstimatedItem> items,  bool notFood)?  $default,) {final _that = this;
switch (_that) {
case _FoodEstimate() when $default != null:
return $default(_that.items,_that.notFood);case _:
  return null;

}
}

}

/// @nodoc


class _FoodEstimate extends FoodEstimate {
  const _FoodEstimate({required  List<EstimatedItem> items, this.notFood = false}): _items = items,super._();
  

/// One per food or drink, in the order the estimate gave them. Empty
/// when [notFood].
 final  List<EstimatedItem> _items;
/// One per food or drink, in the order the estimate gave them. Empty
/// when [notFood].
@override List<EstimatedItem> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

/// Whether there was nothing to log.
@override@JsonKey() final  bool notFood;

/// Create a copy of FoodEstimate
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FoodEstimateCopyWith<_FoodEstimate> get copyWith => __$FoodEstimateCopyWithImpl<_FoodEstimate>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FoodEstimate&&const DeepCollectionEquality().equals(other.items, _items)&&(identical(other.notFood, notFood) || other.notFood == notFood));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_items),notFood);
}

@override
String toString() {
    return 'FoodEstimate(items: $items, notFood: $notFood)';
}


}

/// @nodoc
abstract mixin class _$FoodEstimateCopyWith<$Res> implements $FoodEstimateCopyWith<$Res> {
  factory _$FoodEstimateCopyWith(_FoodEstimate value, $Res Function(_FoodEstimate) _then) = __$FoodEstimateCopyWithImpl;
@override @useResult
$Res call({
 List<EstimatedItem> items, bool notFood
});




}
/// @nodoc
class __$FoodEstimateCopyWithImpl<$Res>
    implements _$FoodEstimateCopyWith<$Res> {
  __$FoodEstimateCopyWithImpl(this._self, this._then);

  final _FoodEstimate _self;
  final $Res Function(_FoodEstimate) _then;

/// Create a copy of FoodEstimate
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? items = null,Object? notFood = null,}) {
  return _then(_FoodEstimate(
items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<EstimatedItem>,notFood: null == notFood ? _self.notFood : notFood // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
