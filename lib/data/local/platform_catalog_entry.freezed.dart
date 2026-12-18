// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'platform_catalog_entry.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PlatformCatalogEntry {

 String get platformId; String get displayName; String get monogram; PlatformColor get color;@PlatformCategoryJsonConverter() PlatformCategory get category; String? get homepageUrl; bool get supportsInAppRead;@ReadChannelJsonConverter() ReadChannel? get readChannel; int? get ruleVersion; List<PlanPreset> get planPresets;
/// Create a copy of PlatformCatalogEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlatformCatalogEntryCopyWith<PlatformCatalogEntry> get copyWith => _$PlatformCatalogEntryCopyWithImpl<PlatformCatalogEntry>(this as PlatformCatalogEntry, _$identity);

  /// Serializes this PlatformCatalogEntry to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PlatformCatalogEntry;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlatformCatalogEntry&&(identical(other.platformId, _this.platformId) || other.platformId == _this.platformId)&&(identical(other.displayName, _this.displayName) || other.displayName == _this.displayName)&&(identical(other.monogram, _this.monogram) || other.monogram == _this.monogram)&&(identical(other.color, _this.color) || other.color == _this.color)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.homepageUrl, _this.homepageUrl) || other.homepageUrl == _this.homepageUrl)&&(identical(other.supportsInAppRead, _this.supportsInAppRead) || other.supportsInAppRead == _this.supportsInAppRead)&&(identical(other.readChannel, _this.readChannel) || other.readChannel == _this.readChannel)&&(identical(other.ruleVersion, _this.ruleVersion) || other.ruleVersion == _this.ruleVersion)&&const DeepCollectionEquality().equals(other.planPresets, _this.planPresets));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PlatformCatalogEntry;
  return Object.hash(runtimeType,_this.platformId,_this.displayName,_this.monogram,_this.color,_this.category,_this.homepageUrl,_this.supportsInAppRead,_this.readChannel,_this.ruleVersion,const DeepCollectionEquality().hash(_this.planPresets));
}

@override
String toString() {
  final _this = this as PlatformCatalogEntry;
  return 'PlatformCatalogEntry(platformId: ${_this.platformId}, displayName: ${_this.displayName}, monogram: ${_this.monogram}, color: ${_this.color}, category: ${_this.category}, homepageUrl: ${_this.homepageUrl}, supportsInAppRead: ${_this.supportsInAppRead}, readChannel: ${_this.readChannel}, ruleVersion: ${_this.ruleVersion}, planPresets: ${_this.planPresets})';
}


}

/// @nodoc
abstract mixin class $PlatformCatalogEntryCopyWith<$Res>  {
  factory $PlatformCatalogEntryCopyWith(PlatformCatalogEntry value, $Res Function(PlatformCatalogEntry) _then) = _$PlatformCatalogEntryCopyWithImpl;
@useResult
$Res call({
 String platformId, String displayName, String monogram, PlatformColor color,@PlatformCategoryJsonConverter() PlatformCategory category, String? homepageUrl, bool supportsInAppRead,@ReadChannelJsonConverter() ReadChannel? readChannel, int? ruleVersion, List<PlanPreset> planPresets
});


$PlatformColorCopyWith<$Res> get color;

}
/// @nodoc
class _$PlatformCatalogEntryCopyWithImpl<$Res>
    implements $PlatformCatalogEntryCopyWith<$Res> {
  _$PlatformCatalogEntryCopyWithImpl(this._self, this._then);

  final PlatformCatalogEntry _self;
  final $Res Function(PlatformCatalogEntry) _then;

/// Create a copy of PlatformCatalogEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? platformId = null,Object? displayName = null,Object? monogram = null,Object? color = null,Object? category = null,Object? homepageUrl = freezed,Object? supportsInAppRead = null,Object? readChannel = freezed,Object? ruleVersion = freezed,Object? planPresets = null,}) {
  return _then(PlatformCatalogEntry(
platformId: null == platformId ? _self.platformId : platformId // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,monogram: null == monogram ? _self.monogram : monogram // ignore: cast_nullable_to_non_nullable
as String,color: null == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as PlatformColor,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as PlatformCategory,homepageUrl: freezed == homepageUrl ? _self.homepageUrl : homepageUrl // ignore: cast_nullable_to_non_nullable
as String?,supportsInAppRead: null == supportsInAppRead ? _self.supportsInAppRead : supportsInAppRead // ignore: cast_nullable_to_non_nullable
as bool,readChannel: freezed == readChannel ? _self.readChannel : readChannel // ignore: cast_nullable_to_non_nullable
as ReadChannel?,ruleVersion: freezed == ruleVersion ? _self.ruleVersion : ruleVersion // ignore: cast_nullable_to_non_nullable
as int?,planPresets: null == planPresets ? _self.planPresets : planPresets // ignore: cast_nullable_to_non_nullable
as List<PlanPreset>,
  ));
}
/// Create a copy of PlatformCatalogEntry
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlatformColorCopyWith<$Res> get color {
  
  return $PlatformColorCopyWith<$Res>(_self.color, (value) {
    return _then(_self.copyWith(color: value));
  });
}
}


/// Adds pattern-matching-related methods to [PlatformCatalogEntry].
extension PlatformCatalogEntryPatterns on PlatformCatalogEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlatformCatalogEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlatformCatalogEntry() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlatformCatalogEntry value)  $default,){
final _that = this;
switch (_that) {
case _PlatformCatalogEntry():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlatformCatalogEntry value)?  $default,){
final _that = this;
switch (_that) {
case _PlatformCatalogEntry() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String platformId,  String displayName,  String monogram,  PlatformColor color, @PlatformCategoryJsonConverter()  PlatformCategory category,  String? homepageUrl,  bool supportsInAppRead, @ReadChannelJsonConverter()  ReadChannel? readChannel,  int? ruleVersion,  List<PlanPreset> planPresets)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlatformCatalogEntry() when $default != null:
return $default(_that.platformId,_that.displayName,_that.monogram,_that.color,_that.category,_that.homepageUrl,_that.supportsInAppRead,_that.readChannel,_that.ruleVersion,_that.planPresets);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String platformId,  String displayName,  String monogram,  PlatformColor color, @PlatformCategoryJsonConverter()  PlatformCategory category,  String? homepageUrl,  bool supportsInAppRead, @ReadChannelJsonConverter()  ReadChannel? readChannel,  int? ruleVersion,  List<PlanPreset> planPresets)  $default,) {final _that = this;
switch (_that) {
case _PlatformCatalogEntry():
return $default(_that.platformId,_that.displayName,_that.monogram,_that.color,_that.category,_that.homepageUrl,_that.supportsInAppRead,_that.readChannel,_that.ruleVersion,_that.planPresets);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String platformId,  String displayName,  String monogram,  PlatformColor color, @PlatformCategoryJsonConverter()  PlatformCategory category,  String? homepageUrl,  bool supportsInAppRead, @ReadChannelJsonConverter()  ReadChannel? readChannel,  int? ruleVersion,  List<PlanPreset> planPresets)?  $default,) {final _that = this;
switch (_that) {
case _PlatformCatalogEntry() when $default != null:
return $default(_that.platformId,_that.displayName,_that.monogram,_that.color,_that.category,_that.homepageUrl,_that.supportsInAppRead,_that.readChannel,_that.ruleVersion,_that.planPresets);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PlatformCatalogEntry extends PlatformCatalogEntry {
  const _PlatformCatalogEntry({required this.platformId, required this.displayName, required this.monogram, required this.color, @PlatformCategoryJsonConverter() this.category = PlatformCategory.other, this.homepageUrl, this.supportsInAppRead = false, @ReadChannelJsonConverter() this.readChannel, this.ruleVersion,  List<PlanPreset> planPresets = const <PlanPreset>[]}): _planPresets = planPresets,super._();
  factory _PlatformCatalogEntry.fromJson(Map<String, dynamic> json) => _$PlatformCatalogEntryFromJson(json);

@override final  String platformId;
@override final  String displayName;
@override final  String monogram;
@override final  PlatformColor color;
@override@JsonKey()@PlatformCategoryJsonConverter() final  PlatformCategory category;
@override final  String? homepageUrl;
@override@JsonKey() final  bool supportsInAppRead;
@override@ReadChannelJsonConverter() final  ReadChannel? readChannel;
@override final  int? ruleVersion;
 final  List<PlanPreset> _planPresets;
@override@JsonKey() List<PlanPreset> get planPresets {
  if (_planPresets is EqualUnmodifiableListView) return _planPresets;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_planPresets);
}


/// Create a copy of PlatformCatalogEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlatformCatalogEntryCopyWith<_PlatformCatalogEntry> get copyWith => __$PlatformCatalogEntryCopyWithImpl<_PlatformCatalogEntry>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PlatformCatalogEntryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlatformCatalogEntry&&(identical(other.platformId, platformId) || other.platformId == platformId)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.monogram, monogram) || other.monogram == monogram)&&(identical(other.color, color) || other.color == color)&&(identical(other.category, category) || other.category == category)&&(identical(other.homepageUrl, homepageUrl) || other.homepageUrl == homepageUrl)&&(identical(other.supportsInAppRead, supportsInAppRead) || other.supportsInAppRead == supportsInAppRead)&&(identical(other.readChannel, readChannel) || other.readChannel == readChannel)&&(identical(other.ruleVersion, ruleVersion) || other.ruleVersion == ruleVersion)&&const DeepCollectionEquality().equals(other.planPresets, _planPresets));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,platformId,displayName,monogram,color,category,homepageUrl,supportsInAppRead,readChannel,ruleVersion,const DeepCollectionEquality().hash(_planPresets));
}

@override
String toString() {
    return 'PlatformCatalogEntry(platformId: $platformId, displayName: $displayName, monogram: $monogram, color: $color, category: $category, homepageUrl: $homepageUrl, supportsInAppRead: $supportsInAppRead, readChannel: $readChannel, ruleVersion: $ruleVersion, planPresets: $planPresets)';
}


}

/// @nodoc
abstract mixin class _$PlatformCatalogEntryCopyWith<$Res> implements $PlatformCatalogEntryCopyWith<$Res> {
  factory _$PlatformCatalogEntryCopyWith(_PlatformCatalogEntry value, $Res Function(_PlatformCatalogEntry) _then) = __$PlatformCatalogEntryCopyWithImpl;
@override @useResult
$Res call({
 String platformId, String displayName, String monogram, PlatformColor color,@PlatformCategoryJsonConverter() PlatformCategory category, String? homepageUrl, bool supportsInAppRead,@ReadChannelJsonConverter() ReadChannel? readChannel, int? ruleVersion, List<PlanPreset> planPresets
});


@override $PlatformColorCopyWith<$Res> get color;

}
/// @nodoc
class __$PlatformCatalogEntryCopyWithImpl<$Res>
    implements _$PlatformCatalogEntryCopyWith<$Res> {
  __$PlatformCatalogEntryCopyWithImpl(this._self, this._then);

  final _PlatformCatalogEntry _self;
  final $Res Function(_PlatformCatalogEntry) _then;

/// Create a copy of PlatformCatalogEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? platformId = null,Object? displayName = null,Object? monogram = null,Object? color = null,Object? category = null,Object? homepageUrl = freezed,Object? supportsInAppRead = null,Object? readChannel = freezed,Object? ruleVersion = freezed,Object? planPresets = null,}) {
  return _then(_PlatformCatalogEntry(
platformId: null == platformId ? _self.platformId : platformId // ignore: cast_nullable_to_non_nullable
as String,displayName: null == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String,monogram: null == monogram ? _self.monogram : monogram // ignore: cast_nullable_to_non_nullable
as String,color: null == color ? _self.color : color // ignore: cast_nullable_to_non_nullable
as PlatformColor,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as PlatformCategory,homepageUrl: freezed == homepageUrl ? _self.homepageUrl : homepageUrl // ignore: cast_nullable_to_non_nullable
as String?,supportsInAppRead: null == supportsInAppRead ? _self.supportsInAppRead : supportsInAppRead // ignore: cast_nullable_to_non_nullable
as bool,readChannel: freezed == readChannel ? _self.readChannel : readChannel // ignore: cast_nullable_to_non_nullable
as ReadChannel?,ruleVersion: freezed == ruleVersion ? _self.ruleVersion : ruleVersion // ignore: cast_nullable_to_non_nullable
as int?,planPresets: null == planPresets ? _self._planPresets : planPresets // ignore: cast_nullable_to_non_nullable
as List<PlanPreset>,
  ));
}

/// Create a copy of PlatformCatalogEntry
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlatformColorCopyWith<$Res> get color {
  
  return $PlatformColorCopyWith<$Res>(_self.color, (value) {
    return _then(_self.copyWith(color: value));
  });
}
}


/// @nodoc
mixin _$PlatformColor {

 String get light; String get dark;
/// Create a copy of PlatformColor
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlatformColorCopyWith<PlatformColor> get copyWith => _$PlatformColorCopyWithImpl<PlatformColor>(this as PlatformColor, _$identity);

  /// Serializes this PlatformColor to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PlatformColor;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlatformColor&&(identical(other.light, _this.light) || other.light == _this.light)&&(identical(other.dark, _this.dark) || other.dark == _this.dark));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PlatformColor;
  return Object.hash(runtimeType,_this.light,_this.dark);
}

@override
String toString() {
  final _this = this as PlatformColor;
  return 'PlatformColor(light: ${_this.light}, dark: ${_this.dark})';
}


}

/// @nodoc
abstract mixin class $PlatformColorCopyWith<$Res>  {
  factory $PlatformColorCopyWith(PlatformColor value, $Res Function(PlatformColor) _then) = _$PlatformColorCopyWithImpl;
@useResult
$Res call({
 String light, String dark
});




}
/// @nodoc
class _$PlatformColorCopyWithImpl<$Res>
    implements $PlatformColorCopyWith<$Res> {
  _$PlatformColorCopyWithImpl(this._self, this._then);

  final PlatformColor _self;
  final $Res Function(PlatformColor) _then;

/// Create a copy of PlatformColor
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? light = null,Object? dark = null,}) {
  return _then(PlatformColor(
light: null == light ? _self.light : light // ignore: cast_nullable_to_non_nullable
as String,dark: null == dark ? _self.dark : dark // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [PlatformColor].
extension PlatformColorPatterns on PlatformColor {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlatformColor value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlatformColor() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlatformColor value)  $default,){
final _that = this;
switch (_that) {
case _PlatformColor():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlatformColor value)?  $default,){
final _that = this;
switch (_that) {
case _PlatformColor() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String light,  String dark)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlatformColor() when $default != null:
return $default(_that.light,_that.dark);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String light,  String dark)  $default,) {final _that = this;
switch (_that) {
case _PlatformColor():
return $default(_that.light,_that.dark);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String light,  String dark)?  $default,) {final _that = this;
switch (_that) {
case _PlatformColor() when $default != null:
return $default(_that.light,_that.dark);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PlatformColor implements PlatformColor {
  const _PlatformColor({required this.light, required this.dark});
  factory _PlatformColor.fromJson(Map<String, dynamic> json) => _$PlatformColorFromJson(json);

@override final  String light;
@override final  String dark;

/// Create a copy of PlatformColor
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlatformColorCopyWith<_PlatformColor> get copyWith => __$PlatformColorCopyWithImpl<_PlatformColor>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PlatformColorToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlatformColor&&(identical(other.light, light) || other.light == light)&&(identical(other.dark, dark) || other.dark == dark));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,light,dark);
}

@override
String toString() {
    return 'PlatformColor(light: $light, dark: $dark)';
}


}

/// @nodoc
abstract mixin class _$PlatformColorCopyWith<$Res> implements $PlatformColorCopyWith<$Res> {
  factory _$PlatformColorCopyWith(_PlatformColor value, $Res Function(_PlatformColor) _then) = __$PlatformColorCopyWithImpl;
@override @useResult
$Res call({
 String light, String dark
});




}
/// @nodoc
class __$PlatformColorCopyWithImpl<$Res>
    implements _$PlatformColorCopyWith<$Res> {
  __$PlatformColorCopyWithImpl(this._self, this._then);

  final _PlatformColor _self;
  final $Res Function(_PlatformColor) _then;

/// Create a copy of PlatformColor
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? light = null,Object? dark = null,}) {
  return _then(_PlatformColor(
light: null == light ? _self.light : light // ignore: cast_nullable_to_non_nullable
as String,dark: null == dark ? _self.dark : dark // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
