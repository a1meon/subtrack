// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'billing_cycle.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$BillingCycle {

 CycleUnit get unit; int get count;
/// Create a copy of BillingCycle
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BillingCycleCopyWith<BillingCycle> get copyWith => _$BillingCycleCopyWithImpl<BillingCycle>(this as BillingCycle, _$identity);

  /// Serializes this BillingCycle to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as BillingCycle;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BillingCycle&&(identical(other.unit, _this.unit) || other.unit == _this.unit)&&(identical(other.count, _this.count) || other.count == _this.count));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as BillingCycle;
  return Object.hash(runtimeType,_this.unit,_this.count);
}

@override
String toString() {
  final _this = this as BillingCycle;
  return 'BillingCycle(unit: ${_this.unit}, count: ${_this.count})';
}


}

/// @nodoc
abstract mixin class $BillingCycleCopyWith<$Res>  {
  factory $BillingCycleCopyWith(BillingCycle value, $Res Function(BillingCycle) _then) = _$BillingCycleCopyWithImpl;
@useResult
$Res call({
 CycleUnit unit, int count
});




}
/// @nodoc
class _$BillingCycleCopyWithImpl<$Res>
    implements $BillingCycleCopyWith<$Res> {
  _$BillingCycleCopyWithImpl(this._self, this._then);

  final BillingCycle _self;
  final $Res Function(BillingCycle) _then;

/// Create a copy of BillingCycle
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? unit = null,Object? count = null,}) {
  return _then(BillingCycle(
unit: null == unit ? _self.unit : unit // ignore: cast_nullable_to_non_nullable
as CycleUnit,count: null == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [BillingCycle].
extension BillingCyclePatterns on BillingCycle {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BillingCycle value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BillingCycle() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BillingCycle value)  $default,){
final _that = this;
switch (_that) {
case _BillingCycle():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BillingCycle value)?  $default,){
final _that = this;
switch (_that) {
case _BillingCycle() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( CycleUnit unit,  int count)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BillingCycle() when $default != null:
return $default(_that.unit,_that.count);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( CycleUnit unit,  int count)  $default,) {final _that = this;
switch (_that) {
case _BillingCycle():
return $default(_that.unit,_that.count);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( CycleUnit unit,  int count)?  $default,) {final _that = this;
switch (_that) {
case _BillingCycle() when $default != null:
return $default(_that.unit,_that.count);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BillingCycle extends BillingCycle {
  const _BillingCycle({required this.unit, this.count = 1}): super._();
  factory _BillingCycle.fromJson(Map<String, dynamic> json) => _$BillingCycleFromJson(json);

@override final  CycleUnit unit;
@override@JsonKey() final  int count;

/// Create a copy of BillingCycle
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BillingCycleCopyWith<_BillingCycle> get copyWith => __$BillingCycleCopyWithImpl<_BillingCycle>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BillingCycleToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _BillingCycle&&(identical(other.unit, unit) || other.unit == unit)&&(identical(other.count, count) || other.count == count));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,unit,count);
}

@override
String toString() {
    return 'BillingCycle(unit: $unit, count: $count)';
}


}

/// @nodoc
abstract mixin class _$BillingCycleCopyWith<$Res> implements $BillingCycleCopyWith<$Res> {
  factory _$BillingCycleCopyWith(_BillingCycle value, $Res Function(_BillingCycle) _then) = __$BillingCycleCopyWithImpl;
@override @useResult
$Res call({
 CycleUnit unit, int count
});




}
/// @nodoc
class __$BillingCycleCopyWithImpl<$Res>
    implements _$BillingCycleCopyWith<$Res> {
  __$BillingCycleCopyWithImpl(this._self, this._then);

  final _BillingCycle _self;
  final $Res Function(_BillingCycle) _then;

/// Create a copy of BillingCycle
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? unit = null,Object? count = null,}) {
  return _then(_BillingCycle(
unit: null == unit ? _self.unit : unit // ignore: cast_nullable_to_non_nullable
as CycleUnit,count: null == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
