// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'plan_preset.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PlanPreset {

 String get planName; int? get priceMinor; String? get currency; CycleUnit get cycleUnit; int get cycleCount;
/// Create a copy of PlanPreset
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlanPresetCopyWith<PlanPreset> get copyWith => _$PlanPresetCopyWithImpl<PlanPreset>(this as PlanPreset, _$identity);

  /// Serializes this PlanPreset to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PlanPreset;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlanPreset&&(identical(other.planName, _this.planName) || other.planName == _this.planName)&&(identical(other.priceMinor, _this.priceMinor) || other.priceMinor == _this.priceMinor)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.cycleUnit, _this.cycleUnit) || other.cycleUnit == _this.cycleUnit)&&(identical(other.cycleCount, _this.cycleCount) || other.cycleCount == _this.cycleCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PlanPreset;
  return Object.hash(runtimeType,_this.planName,_this.priceMinor,_this.currency,_this.cycleUnit,_this.cycleCount);
}

@override
String toString() {
  final _this = this as PlanPreset;
  return 'PlanPreset(planName: ${_this.planName}, priceMinor: ${_this.priceMinor}, currency: ${_this.currency}, cycleUnit: ${_this.cycleUnit}, cycleCount: ${_this.cycleCount})';
}


}

/// @nodoc
abstract mixin class $PlanPresetCopyWith<$Res>  {
  factory $PlanPresetCopyWith(PlanPreset value, $Res Function(PlanPreset) _then) = _$PlanPresetCopyWithImpl;
@useResult
$Res call({
 String planName, int? priceMinor, String? currency, CycleUnit cycleUnit, int cycleCount
});




}
/// @nodoc
class _$PlanPresetCopyWithImpl<$Res>
    implements $PlanPresetCopyWith<$Res> {
  _$PlanPresetCopyWithImpl(this._self, this._then);

  final PlanPreset _self;
  final $Res Function(PlanPreset) _then;

/// Create a copy of PlanPreset
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? planName = null,Object? priceMinor = freezed,Object? currency = freezed,Object? cycleUnit = null,Object? cycleCount = null,}) {
  return _then(PlanPreset(
planName: null == planName ? _self.planName : planName // ignore: cast_nullable_to_non_nullable
as String,priceMinor: freezed == priceMinor ? _self.priceMinor : priceMinor // ignore: cast_nullable_to_non_nullable
as int?,currency: freezed == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String?,cycleUnit: null == cycleUnit ? _self.cycleUnit : cycleUnit // ignore: cast_nullable_to_non_nullable
as CycleUnit,cycleCount: null == cycleCount ? _self.cycleCount : cycleCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [PlanPreset].
extension PlanPresetPatterns on PlanPreset {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlanPreset value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlanPreset() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlanPreset value)  $default,){
final _that = this;
switch (_that) {
case _PlanPreset():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlanPreset value)?  $default,){
final _that = this;
switch (_that) {
case _PlanPreset() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String planName,  int? priceMinor,  String? currency,  CycleUnit cycleUnit,  int cycleCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlanPreset() when $default != null:
return $default(_that.planName,_that.priceMinor,_that.currency,_that.cycleUnit,_that.cycleCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String planName,  int? priceMinor,  String? currency,  CycleUnit cycleUnit,  int cycleCount)  $default,) {final _that = this;
switch (_that) {
case _PlanPreset():
return $default(_that.planName,_that.priceMinor,_that.currency,_that.cycleUnit,_that.cycleCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String planName,  int? priceMinor,  String? currency,  CycleUnit cycleUnit,  int cycleCount)?  $default,) {final _that = this;
switch (_that) {
case _PlanPreset() when $default != null:
return $default(_that.planName,_that.priceMinor,_that.currency,_that.cycleUnit,_that.cycleCount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PlanPreset extends PlanPreset {
  const _PlanPreset({required this.planName, this.priceMinor, this.currency, this.cycleUnit = CycleUnit.month, this.cycleCount = 1}): assert((priceMinor == null) == (currency == null), 'priceMinor and currency must both be set or both be null'),assert(priceMinor == null || priceMinor >= 0, 'priceMinor must be >= 0'),assert(cycleCount >= 1, 'cycleCount must be >= 1'),super._();
  factory _PlanPreset.fromJson(Map<String, dynamic> json) => _$PlanPresetFromJson(json);

@override final  String planName;
@override final  int? priceMinor;
@override final  String? currency;
@override@JsonKey() final  CycleUnit cycleUnit;
@override@JsonKey() final  int cycleCount;

/// Create a copy of PlanPreset
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlanPresetCopyWith<_PlanPreset> get copyWith => __$PlanPresetCopyWithImpl<_PlanPreset>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PlanPresetToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlanPreset&&(identical(other.planName, planName) || other.planName == planName)&&(identical(other.priceMinor, priceMinor) || other.priceMinor == priceMinor)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.cycleUnit, cycleUnit) || other.cycleUnit == cycleUnit)&&(identical(other.cycleCount, cycleCount) || other.cycleCount == cycleCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,planName,priceMinor,currency,cycleUnit,cycleCount);
}

@override
String toString() {
    return 'PlanPreset(planName: $planName, priceMinor: $priceMinor, currency: $currency, cycleUnit: $cycleUnit, cycleCount: $cycleCount)';
}


}

/// @nodoc
abstract mixin class _$PlanPresetCopyWith<$Res> implements $PlanPresetCopyWith<$Res> {
  factory _$PlanPresetCopyWith(_PlanPreset value, $Res Function(_PlanPreset) _then) = __$PlanPresetCopyWithImpl;
@override @useResult
$Res call({
 String planName, int? priceMinor, String? currency, CycleUnit cycleUnit, int cycleCount
});




}
/// @nodoc
class __$PlanPresetCopyWithImpl<$Res>
    implements _$PlanPresetCopyWith<$Res> {
  __$PlanPresetCopyWithImpl(this._self, this._then);

  final _PlanPreset _self;
  final $Res Function(_PlanPreset) _then;

/// Create a copy of PlanPreset
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? planName = null,Object? priceMinor = freezed,Object? currency = freezed,Object? cycleUnit = null,Object? cycleCount = null,}) {
  return _then(_PlanPreset(
planName: null == planName ? _self.planName : planName // ignore: cast_nullable_to_non_nullable
as String,priceMinor: freezed == priceMinor ? _self.priceMinor : priceMinor // ignore: cast_nullable_to_non_nullable
as int?,currency: freezed == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String?,cycleUnit: null == cycleUnit ? _self.cycleUnit : cycleUnit // ignore: cast_nullable_to_non_nullable
as CycleUnit,cycleCount: null == cycleCount ? _self.cycleCount : cycleCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
