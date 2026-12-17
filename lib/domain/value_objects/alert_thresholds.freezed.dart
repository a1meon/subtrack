// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'alert_thresholds.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AlertThresholds {

 int get dangerDays; int get warningDays;
/// Create a copy of AlertThresholds
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AlertThresholdsCopyWith<AlertThresholds> get copyWith => _$AlertThresholdsCopyWithImpl<AlertThresholds>(this as AlertThresholds, _$identity);

  /// Serializes this AlertThresholds to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AlertThresholds;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AlertThresholds&&(identical(other.dangerDays, _this.dangerDays) || other.dangerDays == _this.dangerDays)&&(identical(other.warningDays, _this.warningDays) || other.warningDays == _this.warningDays));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AlertThresholds;
  return Object.hash(runtimeType,_this.dangerDays,_this.warningDays);
}

@override
String toString() {
  final _this = this as AlertThresholds;
  return 'AlertThresholds(dangerDays: ${_this.dangerDays}, warningDays: ${_this.warningDays})';
}


}

/// @nodoc
abstract mixin class $AlertThresholdsCopyWith<$Res>  {
  factory $AlertThresholdsCopyWith(AlertThresholds value, $Res Function(AlertThresholds) _then) = _$AlertThresholdsCopyWithImpl;
@useResult
$Res call({
 int dangerDays, int warningDays
});




}
/// @nodoc
class _$AlertThresholdsCopyWithImpl<$Res>
    implements $AlertThresholdsCopyWith<$Res> {
  _$AlertThresholdsCopyWithImpl(this._self, this._then);

  final AlertThresholds _self;
  final $Res Function(AlertThresholds) _then;

/// Create a copy of AlertThresholds
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? dangerDays = null,Object? warningDays = null,}) {
  return _then(AlertThresholds(
dangerDays: null == dangerDays ? _self.dangerDays : dangerDays // ignore: cast_nullable_to_non_nullable
as int,warningDays: null == warningDays ? _self.warningDays : warningDays // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [AlertThresholds].
extension AlertThresholdsPatterns on AlertThresholds {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AlertThresholds value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AlertThresholds() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AlertThresholds value)  $default,){
final _that = this;
switch (_that) {
case _AlertThresholds():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AlertThresholds value)?  $default,){
final _that = this;
switch (_that) {
case _AlertThresholds() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int dangerDays,  int warningDays)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AlertThresholds() when $default != null:
return $default(_that.dangerDays,_that.warningDays);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int dangerDays,  int warningDays)  $default,) {final _that = this;
switch (_that) {
case _AlertThresholds():
return $default(_that.dangerDays,_that.warningDays);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int dangerDays,  int warningDays)?  $default,) {final _that = this;
switch (_that) {
case _AlertThresholds() when $default != null:
return $default(_that.dangerDays,_that.warningDays);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AlertThresholds implements AlertThresholds {
  const _AlertThresholds({this.dangerDays = 3, this.warningDays = 7});
  factory _AlertThresholds.fromJson(Map<String, dynamic> json) => _$AlertThresholdsFromJson(json);

@override@JsonKey() final  int dangerDays;
@override@JsonKey() final  int warningDays;

/// Create a copy of AlertThresholds
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AlertThresholdsCopyWith<_AlertThresholds> get copyWith => __$AlertThresholdsCopyWithImpl<_AlertThresholds>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AlertThresholdsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AlertThresholds&&(identical(other.dangerDays, dangerDays) || other.dangerDays == dangerDays)&&(identical(other.warningDays, warningDays) || other.warningDays == warningDays));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,dangerDays,warningDays);
}

@override
String toString() {
    return 'AlertThresholds(dangerDays: $dangerDays, warningDays: $warningDays)';
}


}

/// @nodoc
abstract mixin class _$AlertThresholdsCopyWith<$Res> implements $AlertThresholdsCopyWith<$Res> {
  factory _$AlertThresholdsCopyWith(_AlertThresholds value, $Res Function(_AlertThresholds) _then) = __$AlertThresholdsCopyWithImpl;
@override @useResult
$Res call({
 int dangerDays, int warningDays
});




}
/// @nodoc
class __$AlertThresholdsCopyWithImpl<$Res>
    implements _$AlertThresholdsCopyWith<$Res> {
  __$AlertThresholdsCopyWithImpl(this._self, this._then);

  final _AlertThresholds _self;
  final $Res Function(_AlertThresholds) _then;

/// Create a copy of AlertThresholds
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? dangerDays = null,Object? warningDays = null,}) {
  return _then(_AlertThresholds(
dangerDays: null == dangerDays ? _self.dangerDays : dangerDays // ignore: cast_nullable_to_non_nullable
as int,warningDays: null == warningDays ? _self.warningDays : warningDays // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
