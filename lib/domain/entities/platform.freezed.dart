// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'platform.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Platform {

/// Stable slug for built-ins (e.g. `chatgpt`); uuid for custom ones.
 String get id; String get name;/// Monogram icon text, e.g. `RH` (docs/design/03).
 String get monogram;/// Monogram background `#RRGGBB` in light / dark mode.
 String get colorLight; String get colorDark;/// Always null in phase one (§16.7).
 String? get iconUrl;/// User-picked emoji; synced with custom platforms.
 String? get iconEmoji;/// User-picked image; local only, never synced.
 String? get localIconPath; String? get homepageUrl; PlatformCategory get category;/// Optional V2 read channel type enum (`sub_url`, `tpl_v2board`,
/// `tpl_sspanel`, `api_key`). NEVER stores URLs, API keys, or secrets.
 ReadChannel? get readChannel;/// Built-in / OTA catalog plan presets (never synced to `custom_platforms`).
 List<PlanPreset> get planPresets;/// Whether an L2 WebView reader rule exists for this platform.
 bool get supportsWebReader;/// User-created platform.
 bool get isCustom;
/// Create a copy of Platform
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlatformCopyWith<Platform> get copyWith => _$PlatformCopyWithImpl<Platform>(this as Platform, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Platform;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Platform&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.monogram, _this.monogram) || other.monogram == _this.monogram)&&(identical(other.colorLight, _this.colorLight) || other.colorLight == _this.colorLight)&&(identical(other.colorDark, _this.colorDark) || other.colorDark == _this.colorDark)&&(identical(other.iconUrl, _this.iconUrl) || other.iconUrl == _this.iconUrl)&&(identical(other.iconEmoji, _this.iconEmoji) || other.iconEmoji == _this.iconEmoji)&&(identical(other.localIconPath, _this.localIconPath) || other.localIconPath == _this.localIconPath)&&(identical(other.homepageUrl, _this.homepageUrl) || other.homepageUrl == _this.homepageUrl)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.readChannel, _this.readChannel) || other.readChannel == _this.readChannel)&&const DeepCollectionEquality().equals(other.planPresets, _this.planPresets)&&(identical(other.supportsWebReader, _this.supportsWebReader) || other.supportsWebReader == _this.supportsWebReader)&&(identical(other.isCustom, _this.isCustom) || other.isCustom == _this.isCustom));
}


@override
int get hashCode {
  final _this = this as Platform;
  return Object.hash(runtimeType,_this.id,_this.name,_this.monogram,_this.colorLight,_this.colorDark,_this.iconUrl,_this.iconEmoji,_this.localIconPath,_this.homepageUrl,_this.category,_this.readChannel,const DeepCollectionEquality().hash(_this.planPresets),_this.supportsWebReader,_this.isCustom);
}

@override
String toString() {
  final _this = this as Platform;
  return 'Platform(id: ${_this.id}, name: ${_this.name}, monogram: ${_this.monogram}, colorLight: ${_this.colorLight}, colorDark: ${_this.colorDark}, iconUrl: ${_this.iconUrl}, iconEmoji: ${_this.iconEmoji}, localIconPath: ${_this.localIconPath}, homepageUrl: ${_this.homepageUrl}, category: ${_this.category}, readChannel: ${_this.readChannel}, planPresets: ${_this.planPresets}, supportsWebReader: ${_this.supportsWebReader}, isCustom: ${_this.isCustom})';
}


}

/// @nodoc
abstract mixin class $PlatformCopyWith<$Res>  {
  factory $PlatformCopyWith(Platform value, $Res Function(Platform) _then) = _$PlatformCopyWithImpl;
@useResult
$Res call({
 String id, String name, String monogram, String colorLight, String colorDark, String? iconUrl, String? iconEmoji, String? localIconPath, String? homepageUrl, PlatformCategory category, ReadChannel? readChannel, List<PlanPreset> planPresets, bool supportsWebReader, bool isCustom
});




}
/// @nodoc
class _$PlatformCopyWithImpl<$Res>
    implements $PlatformCopyWith<$Res> {
  _$PlatformCopyWithImpl(this._self, this._then);

  final Platform _self;
  final $Res Function(Platform) _then;

/// Create a copy of Platform
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? monogram = null,Object? colorLight = null,Object? colorDark = null,Object? iconUrl = freezed,Object? iconEmoji = freezed,Object? localIconPath = freezed,Object? homepageUrl = freezed,Object? category = null,Object? readChannel = freezed,Object? planPresets = null,Object? supportsWebReader = null,Object? isCustom = null,}) {
  return _then(Platform(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,monogram: null == monogram ? _self.monogram : monogram // ignore: cast_nullable_to_non_nullable
as String,colorLight: null == colorLight ? _self.colorLight : colorLight // ignore: cast_nullable_to_non_nullable
as String,colorDark: null == colorDark ? _self.colorDark : colorDark // ignore: cast_nullable_to_non_nullable
as String,iconUrl: freezed == iconUrl ? _self.iconUrl : iconUrl // ignore: cast_nullable_to_non_nullable
as String?,iconEmoji: freezed == iconEmoji ? _self.iconEmoji : iconEmoji // ignore: cast_nullable_to_non_nullable
as String?,localIconPath: freezed == localIconPath ? _self.localIconPath : localIconPath // ignore: cast_nullable_to_non_nullable
as String?,homepageUrl: freezed == homepageUrl ? _self.homepageUrl : homepageUrl // ignore: cast_nullable_to_non_nullable
as String?,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as PlatformCategory,readChannel: freezed == readChannel ? _self.readChannel : readChannel // ignore: cast_nullable_to_non_nullable
as ReadChannel?,planPresets: null == planPresets ? _self.planPresets : planPresets // ignore: cast_nullable_to_non_nullable
as List<PlanPreset>,supportsWebReader: null == supportsWebReader ? _self.supportsWebReader : supportsWebReader // ignore: cast_nullable_to_non_nullable
as bool,isCustom: null == isCustom ? _self.isCustom : isCustom // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [Platform].
extension PlatformPatterns on Platform {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Platform value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Platform() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Platform value)  $default,){
final _that = this;
switch (_that) {
case _Platform():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Platform value)?  $default,){
final _that = this;
switch (_that) {
case _Platform() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String monogram,  String colorLight,  String colorDark,  String? iconUrl,  String? iconEmoji,  String? localIconPath,  String? homepageUrl,  PlatformCategory category,  ReadChannel? readChannel,  List<PlanPreset> planPresets,  bool supportsWebReader,  bool isCustom)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Platform() when $default != null:
return $default(_that.id,_that.name,_that.monogram,_that.colorLight,_that.colorDark,_that.iconUrl,_that.iconEmoji,_that.localIconPath,_that.homepageUrl,_that.category,_that.readChannel,_that.planPresets,_that.supportsWebReader,_that.isCustom);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String monogram,  String colorLight,  String colorDark,  String? iconUrl,  String? iconEmoji,  String? localIconPath,  String? homepageUrl,  PlatformCategory category,  ReadChannel? readChannel,  List<PlanPreset> planPresets,  bool supportsWebReader,  bool isCustom)  $default,) {final _that = this;
switch (_that) {
case _Platform():
return $default(_that.id,_that.name,_that.monogram,_that.colorLight,_that.colorDark,_that.iconUrl,_that.iconEmoji,_that.localIconPath,_that.homepageUrl,_that.category,_that.readChannel,_that.planPresets,_that.supportsWebReader,_that.isCustom);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String monogram,  String colorLight,  String colorDark,  String? iconUrl,  String? iconEmoji,  String? localIconPath,  String? homepageUrl,  PlatformCategory category,  ReadChannel? readChannel,  List<PlanPreset> planPresets,  bool supportsWebReader,  bool isCustom)?  $default,) {final _that = this;
switch (_that) {
case _Platform() when $default != null:
return $default(_that.id,_that.name,_that.monogram,_that.colorLight,_that.colorDark,_that.iconUrl,_that.iconEmoji,_that.localIconPath,_that.homepageUrl,_that.category,_that.readChannel,_that.planPresets,_that.supportsWebReader,_that.isCustom);case _:
  return null;

}
}

}

/// @nodoc


class _Platform implements Platform {
  const _Platform({required this.id, required this.name, required this.monogram, required this.colorLight, required this.colorDark, this.iconUrl, this.iconEmoji, this.localIconPath, this.homepageUrl, this.category = PlatformCategory.other, this.readChannel,  List<PlanPreset> planPresets = const <PlanPreset>[], this.supportsWebReader = false, this.isCustom = false}): _planPresets = planPresets;
  

/// Stable slug for built-ins (e.g. `chatgpt`); uuid for custom ones.
@override final  String id;
@override final  String name;
/// Monogram icon text, e.g. `RH` (docs/design/03).
@override final  String monogram;
/// Monogram background `#RRGGBB` in light / dark mode.
@override final  String colorLight;
@override final  String colorDark;
/// Always null in phase one (§16.7).
@override final  String? iconUrl;
/// User-picked emoji; synced with custom platforms.
@override final  String? iconEmoji;
/// User-picked image; local only, never synced.
@override final  String? localIconPath;
@override final  String? homepageUrl;
@override@JsonKey() final  PlatformCategory category;
/// Optional V2 read channel type enum (`sub_url`, `tpl_v2board`,
/// `tpl_sspanel`, `api_key`). NEVER stores URLs, API keys, or secrets.
@override final  ReadChannel? readChannel;
/// Built-in / OTA catalog plan presets (never synced to `custom_platforms`).
 final  List<PlanPreset> _planPresets;
/// Built-in / OTA catalog plan presets (never synced to `custom_platforms`).
@override@JsonKey() List<PlanPreset> get planPresets {
  if (_planPresets is EqualUnmodifiableListView) return _planPresets;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_planPresets);
}

/// Whether an L2 WebView reader rule exists for this platform.
@override@JsonKey() final  bool supportsWebReader;
/// User-created platform.
@override@JsonKey() final  bool isCustom;

/// Create a copy of Platform
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlatformCopyWith<_Platform> get copyWith => __$PlatformCopyWithImpl<_Platform>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Platform&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.monogram, monogram) || other.monogram == monogram)&&(identical(other.colorLight, colorLight) || other.colorLight == colorLight)&&(identical(other.colorDark, colorDark) || other.colorDark == colorDark)&&(identical(other.iconUrl, iconUrl) || other.iconUrl == iconUrl)&&(identical(other.iconEmoji, iconEmoji) || other.iconEmoji == iconEmoji)&&(identical(other.localIconPath, localIconPath) || other.localIconPath == localIconPath)&&(identical(other.homepageUrl, homepageUrl) || other.homepageUrl == homepageUrl)&&(identical(other.category, category) || other.category == category)&&(identical(other.readChannel, readChannel) || other.readChannel == readChannel)&&const DeepCollectionEquality().equals(other.planPresets, _planPresets)&&(identical(other.supportsWebReader, supportsWebReader) || other.supportsWebReader == supportsWebReader)&&(identical(other.isCustom, isCustom) || other.isCustom == isCustom));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,name,monogram,colorLight,colorDark,iconUrl,iconEmoji,localIconPath,homepageUrl,category,readChannel,const DeepCollectionEquality().hash(_planPresets),supportsWebReader,isCustom);
}

@override
String toString() {
    return 'Platform(id: $id, name: $name, monogram: $monogram, colorLight: $colorLight, colorDark: $colorDark, iconUrl: $iconUrl, iconEmoji: $iconEmoji, localIconPath: $localIconPath, homepageUrl: $homepageUrl, category: $category, readChannel: $readChannel, planPresets: $planPresets, supportsWebReader: $supportsWebReader, isCustom: $isCustom)';
}


}

/// @nodoc
abstract mixin class _$PlatformCopyWith<$Res> implements $PlatformCopyWith<$Res> {
  factory _$PlatformCopyWith(_Platform value, $Res Function(_Platform) _then) = __$PlatformCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String monogram, String colorLight, String colorDark, String? iconUrl, String? iconEmoji, String? localIconPath, String? homepageUrl, PlatformCategory category, ReadChannel? readChannel, List<PlanPreset> planPresets, bool supportsWebReader, bool isCustom
});




}
/// @nodoc
class __$PlatformCopyWithImpl<$Res>
    implements _$PlatformCopyWith<$Res> {
  __$PlatformCopyWithImpl(this._self, this._then);

  final _Platform _self;
  final $Res Function(_Platform) _then;

/// Create a copy of Platform
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? monogram = null,Object? colorLight = null,Object? colorDark = null,Object? iconUrl = freezed,Object? iconEmoji = freezed,Object? localIconPath = freezed,Object? homepageUrl = freezed,Object? category = null,Object? readChannel = freezed,Object? planPresets = null,Object? supportsWebReader = null,Object? isCustom = null,}) {
  return _then(_Platform(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,monogram: null == monogram ? _self.monogram : monogram // ignore: cast_nullable_to_non_nullable
as String,colorLight: null == colorLight ? _self.colorLight : colorLight // ignore: cast_nullable_to_non_nullable
as String,colorDark: null == colorDark ? _self.colorDark : colorDark // ignore: cast_nullable_to_non_nullable
as String,iconUrl: freezed == iconUrl ? _self.iconUrl : iconUrl // ignore: cast_nullable_to_non_nullable
as String?,iconEmoji: freezed == iconEmoji ? _self.iconEmoji : iconEmoji // ignore: cast_nullable_to_non_nullable
as String?,localIconPath: freezed == localIconPath ? _self.localIconPath : localIconPath // ignore: cast_nullable_to_non_nullable
as String?,homepageUrl: freezed == homepageUrl ? _self.homepageUrl : homepageUrl // ignore: cast_nullable_to_non_nullable
as String?,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as PlatformCategory,readChannel: freezed == readChannel ? _self.readChannel : readChannel // ignore: cast_nullable_to_non_nullable
as ReadChannel?,planPresets: null == planPresets ? _self._planPresets : planPresets // ignore: cast_nullable_to_non_nullable
as List<PlanPreset>,supportsWebReader: null == supportsWebReader ? _self.supportsWebReader : supportsWebReader // ignore: cast_nullable_to_non_nullable
as bool,isCustom: null == isCustom ? _self.isCustom : isCustom // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
