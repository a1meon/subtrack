// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'appearance_settings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AppearanceSettings {

 AppAppearanceMode get mode; int get dayStartMinutes; int get dayEndMinutes;
/// Create a copy of AppearanceSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppearanceSettingsCopyWith<AppearanceSettings> get copyWith => _$AppearanceSettingsCopyWithImpl<AppearanceSettings>(this as AppearanceSettings, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AppearanceSettings;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppearanceSettings&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&(identical(other.dayStartMinutes, _this.dayStartMinutes) || other.dayStartMinutes == _this.dayStartMinutes)&&(identical(other.dayEndMinutes, _this.dayEndMinutes) || other.dayEndMinutes == _this.dayEndMinutes));
}


@override
int get hashCode {
  final _this = this as AppearanceSettings;
  return Object.hash(runtimeType,_this.mode,_this.dayStartMinutes,_this.dayEndMinutes);
}

@override
String toString() {
  final _this = this as AppearanceSettings;
  return 'AppearanceSettings(mode: ${_this.mode}, dayStartMinutes: ${_this.dayStartMinutes}, dayEndMinutes: ${_this.dayEndMinutes})';
}


}

/// @nodoc
abstract mixin class $AppearanceSettingsCopyWith<$Res>  {
  factory $AppearanceSettingsCopyWith(AppearanceSettings value, $Res Function(AppearanceSettings) _then) = _$AppearanceSettingsCopyWithImpl;
@useResult
$Res call({
 AppAppearanceMode mode, int dayStartMinutes, int dayEndMinutes
});




}
/// @nodoc
class _$AppearanceSettingsCopyWithImpl<$Res>
    implements $AppearanceSettingsCopyWith<$Res> {
  _$AppearanceSettingsCopyWithImpl(this._self, this._then);

  final AppearanceSettings _self;
  final $Res Function(AppearanceSettings) _then;

/// Create a copy of AppearanceSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mode = null,Object? dayStartMinutes = null,Object? dayEndMinutes = null,}) {
  return _then(AppearanceSettings(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as AppAppearanceMode,dayStartMinutes: null == dayStartMinutes ? _self.dayStartMinutes : dayStartMinutes // ignore: cast_nullable_to_non_nullable
as int,dayEndMinutes: null == dayEndMinutes ? _self.dayEndMinutes : dayEndMinutes // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [AppearanceSettings].
extension AppearanceSettingsPatterns on AppearanceSettings {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppearanceSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppearanceSettings() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppearanceSettings value)  $default,){
final _that = this;
switch (_that) {
case _AppearanceSettings():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppearanceSettings value)?  $default,){
final _that = this;
switch (_that) {
case _AppearanceSettings() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( AppAppearanceMode mode,  int dayStartMinutes,  int dayEndMinutes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppearanceSettings() when $default != null:
return $default(_that.mode,_that.dayStartMinutes,_that.dayEndMinutes);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( AppAppearanceMode mode,  int dayStartMinutes,  int dayEndMinutes)  $default,) {final _that = this;
switch (_that) {
case _AppearanceSettings():
return $default(_that.mode,_that.dayStartMinutes,_that.dayEndMinutes);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( AppAppearanceMode mode,  int dayStartMinutes,  int dayEndMinutes)?  $default,) {final _that = this;
switch (_that) {
case _AppearanceSettings() when $default != null:
return $default(_that.mode,_that.dayStartMinutes,_that.dayEndMinutes);case _:
  return null;

}
}

}

/// @nodoc


class _AppearanceSettings extends AppearanceSettings {
  const _AppearanceSettings({this.mode = AppAppearanceMode.system, this.dayStartMinutes = defaultAppearanceDayStartMinutes, this.dayEndMinutes = defaultAppearanceDayEndMinutes}): assert(dayStartMinutes >= 0 && dayStartMinutes < minutesPerDay, 'dayStartMinutes must be in 0..1439'),assert(dayEndMinutes >= 0 && dayEndMinutes < minutesPerDay, 'dayEndMinutes must be in 0..1439'),super._();
  

@override@JsonKey() final  AppAppearanceMode mode;
@override@JsonKey() final  int dayStartMinutes;
@override@JsonKey() final  int dayEndMinutes;

/// Create a copy of AppearanceSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppearanceSettingsCopyWith<_AppearanceSettings> get copyWith => __$AppearanceSettingsCopyWithImpl<_AppearanceSettings>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppearanceSettings&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.dayStartMinutes, dayStartMinutes) || other.dayStartMinutes == dayStartMinutes)&&(identical(other.dayEndMinutes, dayEndMinutes) || other.dayEndMinutes == dayEndMinutes));
}


@override
int get hashCode {
    return Object.hash(runtimeType,mode,dayStartMinutes,dayEndMinutes);
}

@override
String toString() {
    return 'AppearanceSettings(mode: $mode, dayStartMinutes: $dayStartMinutes, dayEndMinutes: $dayEndMinutes)';
}


}

/// @nodoc
abstract mixin class _$AppearanceSettingsCopyWith<$Res> implements $AppearanceSettingsCopyWith<$Res> {
  factory _$AppearanceSettingsCopyWith(_AppearanceSettings value, $Res Function(_AppearanceSettings) _then) = __$AppearanceSettingsCopyWithImpl;
@override @useResult
$Res call({
 AppAppearanceMode mode, int dayStartMinutes, int dayEndMinutes
});




}
/// @nodoc
class __$AppearanceSettingsCopyWithImpl<$Res>
    implements _$AppearanceSettingsCopyWith<$Res> {
  __$AppearanceSettingsCopyWithImpl(this._self, this._then);

  final _AppearanceSettings _self;
  final $Res Function(_AppearanceSettings) _then;

/// Create a copy of AppearanceSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? mode = null,Object? dayStartMinutes = null,Object? dayEndMinutes = null,}) {
  return _then(_AppearanceSettings(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as AppAppearanceMode,dayStartMinutes: null == dayStartMinutes ? _self.dayStartMinutes : dayStartMinutes // ignore: cast_nullable_to_non_nullable
as int,dayEndMinutes: null == dayEndMinutes ? _self.dayEndMinutes : dayEndMinutes // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
