// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_update_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AppUpdateState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AppUpdateState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AppUpdateState()';
}


}

/// @nodoc
class $AppUpdateStateCopyWith<$Res>  {
$AppUpdateStateCopyWith(AppUpdateState _, $Res Function(AppUpdateState) __);
}


/// Adds pattern-matching-related methods to [AppUpdateState].
extension AppUpdateStatePatterns on AppUpdateState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( AppUpdateIdle value)?  idle,TResult Function( AppUpdateChecking value)?  checking,TResult Function( AppUpdateStateUpToDate value)?  upToDate,TResult Function( AppUpdateStateAvailable value)?  available,TResult Function( AppUpdateDownloading value)?  downloading,TResult Function( AppUpdateVerifying value)?  verifying,TResult Function( AppUpdateReadyToInstall value)?  readyToInstall,TResult Function( AppUpdateError value)?  error,required TResult orElse(),}){
final _that = this;
switch (_that) {
case AppUpdateIdle() when idle != null:
return idle(_that);case AppUpdateChecking() when checking != null:
return checking(_that);case AppUpdateStateUpToDate() when upToDate != null:
return upToDate(_that);case AppUpdateStateAvailable() when available != null:
return available(_that);case AppUpdateDownloading() when downloading != null:
return downloading(_that);case AppUpdateVerifying() when verifying != null:
return verifying(_that);case AppUpdateReadyToInstall() when readyToInstall != null:
return readyToInstall(_that);case AppUpdateError() when error != null:
return error(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( AppUpdateIdle value)  idle,required TResult Function( AppUpdateChecking value)  checking,required TResult Function( AppUpdateStateUpToDate value)  upToDate,required TResult Function( AppUpdateStateAvailable value)  available,required TResult Function( AppUpdateDownloading value)  downloading,required TResult Function( AppUpdateVerifying value)  verifying,required TResult Function( AppUpdateReadyToInstall value)  readyToInstall,required TResult Function( AppUpdateError value)  error,}){
final _that = this;
switch (_that) {
case AppUpdateIdle():
return idle(_that);case AppUpdateChecking():
return checking(_that);case AppUpdateStateUpToDate():
return upToDate(_that);case AppUpdateStateAvailable():
return available(_that);case AppUpdateDownloading():
return downloading(_that);case AppUpdateVerifying():
return verifying(_that);case AppUpdateReadyToInstall():
return readyToInstall(_that);case AppUpdateError():
return error(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( AppUpdateIdle value)?  idle,TResult? Function( AppUpdateChecking value)?  checking,TResult? Function( AppUpdateStateUpToDate value)?  upToDate,TResult? Function( AppUpdateStateAvailable value)?  available,TResult? Function( AppUpdateDownloading value)?  downloading,TResult? Function( AppUpdateVerifying value)?  verifying,TResult? Function( AppUpdateReadyToInstall value)?  readyToInstall,TResult? Function( AppUpdateError value)?  error,}){
final _that = this;
switch (_that) {
case AppUpdateIdle() when idle != null:
return idle(_that);case AppUpdateChecking() when checking != null:
return checking(_that);case AppUpdateStateUpToDate() when upToDate != null:
return upToDate(_that);case AppUpdateStateAvailable() when available != null:
return available(_that);case AppUpdateDownloading() when downloading != null:
return downloading(_that);case AppUpdateVerifying() when verifying != null:
return verifying(_that);case AppUpdateReadyToInstall() when readyToInstall != null:
return readyToInstall(_that);case AppUpdateError() when error != null:
return error(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( DateTime? lastCheckedAt)?  idle,TResult Function( DateTime? lastCheckedAt)?  checking,TResult Function( String currentVersion,  UpdateSource source,  DateTime checkedAt)?  upToDate,TResult Function( AppUpdateRelease release,  String currentVersion,  DateTime checkedAt,  bool isForceUpdate,  bool isDismissed)?  available,TResult Function( AppUpdateRelease release,  UpdateSource source,  int receivedBytes,  int? totalBytes,  double? progress)?  downloading,TResult Function( AppUpdateRelease release,  String filePath)?  verifying,TResult Function( AppUpdateRelease release,  String filePath,  String sha256)?  readyToInstall,TResult Function( AppUpdateErrorKind kind,  String message,  DateTime? lastCheckedAt,  AppUpdateRelease? release)?  error,required TResult orElse(),}) {final _that = this;
switch (_that) {
case AppUpdateIdle() when idle != null:
return idle(_that.lastCheckedAt);case AppUpdateChecking() when checking != null:
return checking(_that.lastCheckedAt);case AppUpdateStateUpToDate() when upToDate != null:
return upToDate(_that.currentVersion,_that.source,_that.checkedAt);case AppUpdateStateAvailable() when available != null:
return available(_that.release,_that.currentVersion,_that.checkedAt,_that.isForceUpdate,_that.isDismissed);case AppUpdateDownloading() when downloading != null:
return downloading(_that.release,_that.source,_that.receivedBytes,_that.totalBytes,_that.progress);case AppUpdateVerifying() when verifying != null:
return verifying(_that.release,_that.filePath);case AppUpdateReadyToInstall() when readyToInstall != null:
return readyToInstall(_that.release,_that.filePath,_that.sha256);case AppUpdateError() when error != null:
return error(_that.kind,_that.message,_that.lastCheckedAt,_that.release);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( DateTime? lastCheckedAt)  idle,required TResult Function( DateTime? lastCheckedAt)  checking,required TResult Function( String currentVersion,  UpdateSource source,  DateTime checkedAt)  upToDate,required TResult Function( AppUpdateRelease release,  String currentVersion,  DateTime checkedAt,  bool isForceUpdate,  bool isDismissed)  available,required TResult Function( AppUpdateRelease release,  UpdateSource source,  int receivedBytes,  int? totalBytes,  double? progress)  downloading,required TResult Function( AppUpdateRelease release,  String filePath)  verifying,required TResult Function( AppUpdateRelease release,  String filePath,  String sha256)  readyToInstall,required TResult Function( AppUpdateErrorKind kind,  String message,  DateTime? lastCheckedAt,  AppUpdateRelease? release)  error,}) {final _that = this;
switch (_that) {
case AppUpdateIdle():
return idle(_that.lastCheckedAt);case AppUpdateChecking():
return checking(_that.lastCheckedAt);case AppUpdateStateUpToDate():
return upToDate(_that.currentVersion,_that.source,_that.checkedAt);case AppUpdateStateAvailable():
return available(_that.release,_that.currentVersion,_that.checkedAt,_that.isForceUpdate,_that.isDismissed);case AppUpdateDownloading():
return downloading(_that.release,_that.source,_that.receivedBytes,_that.totalBytes,_that.progress);case AppUpdateVerifying():
return verifying(_that.release,_that.filePath);case AppUpdateReadyToInstall():
return readyToInstall(_that.release,_that.filePath,_that.sha256);case AppUpdateError():
return error(_that.kind,_that.message,_that.lastCheckedAt,_that.release);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( DateTime? lastCheckedAt)?  idle,TResult? Function( DateTime? lastCheckedAt)?  checking,TResult? Function( String currentVersion,  UpdateSource source,  DateTime checkedAt)?  upToDate,TResult? Function( AppUpdateRelease release,  String currentVersion,  DateTime checkedAt,  bool isForceUpdate,  bool isDismissed)?  available,TResult? Function( AppUpdateRelease release,  UpdateSource source,  int receivedBytes,  int? totalBytes,  double? progress)?  downloading,TResult? Function( AppUpdateRelease release,  String filePath)?  verifying,TResult? Function( AppUpdateRelease release,  String filePath,  String sha256)?  readyToInstall,TResult? Function( AppUpdateErrorKind kind,  String message,  DateTime? lastCheckedAt,  AppUpdateRelease? release)?  error,}) {final _that = this;
switch (_that) {
case AppUpdateIdle() when idle != null:
return idle(_that.lastCheckedAt);case AppUpdateChecking() when checking != null:
return checking(_that.lastCheckedAt);case AppUpdateStateUpToDate() when upToDate != null:
return upToDate(_that.currentVersion,_that.source,_that.checkedAt);case AppUpdateStateAvailable() when available != null:
return available(_that.release,_that.currentVersion,_that.checkedAt,_that.isForceUpdate,_that.isDismissed);case AppUpdateDownloading() when downloading != null:
return downloading(_that.release,_that.source,_that.receivedBytes,_that.totalBytes,_that.progress);case AppUpdateVerifying() when verifying != null:
return verifying(_that.release,_that.filePath);case AppUpdateReadyToInstall() when readyToInstall != null:
return readyToInstall(_that.release,_that.filePath,_that.sha256);case AppUpdateError() when error != null:
return error(_that.kind,_that.message,_that.lastCheckedAt,_that.release);case _:
  return null;

}
}

}

/// @nodoc


class AppUpdateIdle extends AppUpdateState {
  const AppUpdateIdle({this.lastCheckedAt}): super._();
  

 final  DateTime? lastCheckedAt;

/// Create a copy of AppUpdateState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppUpdateIdleCopyWith<AppUpdateIdle> get copyWith => _$AppUpdateIdleCopyWithImpl<AppUpdateIdle>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AppUpdateIdle&&(identical(other.lastCheckedAt, lastCheckedAt) || other.lastCheckedAt == lastCheckedAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,lastCheckedAt);
}

@override
String toString() {
    return 'AppUpdateState.idle(lastCheckedAt: $lastCheckedAt)';
}


}

/// @nodoc
abstract mixin class $AppUpdateIdleCopyWith<$Res> implements $AppUpdateStateCopyWith<$Res> {
  factory $AppUpdateIdleCopyWith(AppUpdateIdle value, $Res Function(AppUpdateIdle) _then) = _$AppUpdateIdleCopyWithImpl;
@useResult
$Res call({
 DateTime? lastCheckedAt
});




}
/// @nodoc
class _$AppUpdateIdleCopyWithImpl<$Res>
    implements $AppUpdateIdleCopyWith<$Res> {
  _$AppUpdateIdleCopyWithImpl(this._self, this._then);

  final AppUpdateIdle _self;
  final $Res Function(AppUpdateIdle) _then;

/// Create a copy of AppUpdateState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? lastCheckedAt = freezed,}) {
  return _then(AppUpdateIdle(
lastCheckedAt: freezed == lastCheckedAt ? _self.lastCheckedAt : lastCheckedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

/// @nodoc


class AppUpdateChecking extends AppUpdateState {
  const AppUpdateChecking({this.lastCheckedAt}): super._();
  

 final  DateTime? lastCheckedAt;

/// Create a copy of AppUpdateState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppUpdateCheckingCopyWith<AppUpdateChecking> get copyWith => _$AppUpdateCheckingCopyWithImpl<AppUpdateChecking>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AppUpdateChecking&&(identical(other.lastCheckedAt, lastCheckedAt) || other.lastCheckedAt == lastCheckedAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,lastCheckedAt);
}

@override
String toString() {
    return 'AppUpdateState.checking(lastCheckedAt: $lastCheckedAt)';
}


}

/// @nodoc
abstract mixin class $AppUpdateCheckingCopyWith<$Res> implements $AppUpdateStateCopyWith<$Res> {
  factory $AppUpdateCheckingCopyWith(AppUpdateChecking value, $Res Function(AppUpdateChecking) _then) = _$AppUpdateCheckingCopyWithImpl;
@useResult
$Res call({
 DateTime? lastCheckedAt
});




}
/// @nodoc
class _$AppUpdateCheckingCopyWithImpl<$Res>
    implements $AppUpdateCheckingCopyWith<$Res> {
  _$AppUpdateCheckingCopyWithImpl(this._self, this._then);

  final AppUpdateChecking _self;
  final $Res Function(AppUpdateChecking) _then;

/// Create a copy of AppUpdateState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? lastCheckedAt = freezed,}) {
  return _then(AppUpdateChecking(
lastCheckedAt: freezed == lastCheckedAt ? _self.lastCheckedAt : lastCheckedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

/// @nodoc


class AppUpdateStateUpToDate extends AppUpdateState {
  const AppUpdateStateUpToDate({required this.currentVersion, required this.source, required this.checkedAt}): super._();
  

 final  String currentVersion;
 final  UpdateSource source;
 final  DateTime checkedAt;

/// Create a copy of AppUpdateState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppUpdateStateUpToDateCopyWith<AppUpdateStateUpToDate> get copyWith => _$AppUpdateStateUpToDateCopyWithImpl<AppUpdateStateUpToDate>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AppUpdateStateUpToDate&&(identical(other.currentVersion, currentVersion) || other.currentVersion == currentVersion)&&(identical(other.source, source) || other.source == source)&&(identical(other.checkedAt, checkedAt) || other.checkedAt == checkedAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,currentVersion,source,checkedAt);
}

@override
String toString() {
    return 'AppUpdateState.upToDate(currentVersion: $currentVersion, source: $source, checkedAt: $checkedAt)';
}


}

/// @nodoc
abstract mixin class $AppUpdateStateUpToDateCopyWith<$Res> implements $AppUpdateStateCopyWith<$Res> {
  factory $AppUpdateStateUpToDateCopyWith(AppUpdateStateUpToDate value, $Res Function(AppUpdateStateUpToDate) _then) = _$AppUpdateStateUpToDateCopyWithImpl;
@useResult
$Res call({
 String currentVersion, UpdateSource source, DateTime checkedAt
});




}
/// @nodoc
class _$AppUpdateStateUpToDateCopyWithImpl<$Res>
    implements $AppUpdateStateUpToDateCopyWith<$Res> {
  _$AppUpdateStateUpToDateCopyWithImpl(this._self, this._then);

  final AppUpdateStateUpToDate _self;
  final $Res Function(AppUpdateStateUpToDate) _then;

/// Create a copy of AppUpdateState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? currentVersion = null,Object? source = null,Object? checkedAt = null,}) {
  return _then(AppUpdateStateUpToDate(
currentVersion: null == currentVersion ? _self.currentVersion : currentVersion // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as UpdateSource,checkedAt: null == checkedAt ? _self.checkedAt : checkedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

/// @nodoc


class AppUpdateStateAvailable extends AppUpdateState {
  const AppUpdateStateAvailable({required this.release, required this.currentVersion, required this.checkedAt, this.isForceUpdate = false, this.isDismissed = false}): super._();
  

 final  AppUpdateRelease release;
 final  String currentVersion;
 final  DateTime checkedAt;
@JsonKey() final  bool isForceUpdate;
@JsonKey() final  bool isDismissed;

/// Create a copy of AppUpdateState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppUpdateStateAvailableCopyWith<AppUpdateStateAvailable> get copyWith => _$AppUpdateStateAvailableCopyWithImpl<AppUpdateStateAvailable>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AppUpdateStateAvailable&&(identical(other.release, release) || other.release == release)&&(identical(other.currentVersion, currentVersion) || other.currentVersion == currentVersion)&&(identical(other.checkedAt, checkedAt) || other.checkedAt == checkedAt)&&(identical(other.isForceUpdate, isForceUpdate) || other.isForceUpdate == isForceUpdate)&&(identical(other.isDismissed, isDismissed) || other.isDismissed == isDismissed));
}


@override
int get hashCode {
    return Object.hash(runtimeType,release,currentVersion,checkedAt,isForceUpdate,isDismissed);
}

@override
String toString() {
    return 'AppUpdateState.available(release: $release, currentVersion: $currentVersion, checkedAt: $checkedAt, isForceUpdate: $isForceUpdate, isDismissed: $isDismissed)';
}


}

/// @nodoc
abstract mixin class $AppUpdateStateAvailableCopyWith<$Res> implements $AppUpdateStateCopyWith<$Res> {
  factory $AppUpdateStateAvailableCopyWith(AppUpdateStateAvailable value, $Res Function(AppUpdateStateAvailable) _then) = _$AppUpdateStateAvailableCopyWithImpl;
@useResult
$Res call({
 AppUpdateRelease release, String currentVersion, DateTime checkedAt, bool isForceUpdate, bool isDismissed
});




}
/// @nodoc
class _$AppUpdateStateAvailableCopyWithImpl<$Res>
    implements $AppUpdateStateAvailableCopyWith<$Res> {
  _$AppUpdateStateAvailableCopyWithImpl(this._self, this._then);

  final AppUpdateStateAvailable _self;
  final $Res Function(AppUpdateStateAvailable) _then;

/// Create a copy of AppUpdateState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? release = null,Object? currentVersion = null,Object? checkedAt = null,Object? isForceUpdate = null,Object? isDismissed = null,}) {
  return _then(AppUpdateStateAvailable(
release: null == release ? _self.release : release // ignore: cast_nullable_to_non_nullable
as AppUpdateRelease,currentVersion: null == currentVersion ? _self.currentVersion : currentVersion // ignore: cast_nullable_to_non_nullable
as String,checkedAt: null == checkedAt ? _self.checkedAt : checkedAt // ignore: cast_nullable_to_non_nullable
as DateTime,isForceUpdate: null == isForceUpdate ? _self.isForceUpdate : isForceUpdate // ignore: cast_nullable_to_non_nullable
as bool,isDismissed: null == isDismissed ? _self.isDismissed : isDismissed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class AppUpdateDownloading extends AppUpdateState {
  const AppUpdateDownloading({required this.release, required this.source, required this.receivedBytes, this.totalBytes, this.progress}): super._();
  

 final  AppUpdateRelease release;
 final  UpdateSource source;
 final  int receivedBytes;
 final  int? totalBytes;
 final  double? progress;

/// Create a copy of AppUpdateState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppUpdateDownloadingCopyWith<AppUpdateDownloading> get copyWith => _$AppUpdateDownloadingCopyWithImpl<AppUpdateDownloading>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AppUpdateDownloading&&(identical(other.release, release) || other.release == release)&&(identical(other.source, source) || other.source == source)&&(identical(other.receivedBytes, receivedBytes) || other.receivedBytes == receivedBytes)&&(identical(other.totalBytes, totalBytes) || other.totalBytes == totalBytes)&&(identical(other.progress, progress) || other.progress == progress));
}


@override
int get hashCode {
    return Object.hash(runtimeType,release,source,receivedBytes,totalBytes,progress);
}

@override
String toString() {
    return 'AppUpdateState.downloading(release: $release, source: $source, receivedBytes: $receivedBytes, totalBytes: $totalBytes, progress: $progress)';
}


}

/// @nodoc
abstract mixin class $AppUpdateDownloadingCopyWith<$Res> implements $AppUpdateStateCopyWith<$Res> {
  factory $AppUpdateDownloadingCopyWith(AppUpdateDownloading value, $Res Function(AppUpdateDownloading) _then) = _$AppUpdateDownloadingCopyWithImpl;
@useResult
$Res call({
 AppUpdateRelease release, UpdateSource source, int receivedBytes, int? totalBytes, double? progress
});




}
/// @nodoc
class _$AppUpdateDownloadingCopyWithImpl<$Res>
    implements $AppUpdateDownloadingCopyWith<$Res> {
  _$AppUpdateDownloadingCopyWithImpl(this._self, this._then);

  final AppUpdateDownloading _self;
  final $Res Function(AppUpdateDownloading) _then;

/// Create a copy of AppUpdateState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? release = null,Object? source = null,Object? receivedBytes = null,Object? totalBytes = freezed,Object? progress = freezed,}) {
  return _then(AppUpdateDownloading(
release: null == release ? _self.release : release // ignore: cast_nullable_to_non_nullable
as AppUpdateRelease,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as UpdateSource,receivedBytes: null == receivedBytes ? _self.receivedBytes : receivedBytes // ignore: cast_nullable_to_non_nullable
as int,totalBytes: freezed == totalBytes ? _self.totalBytes : totalBytes // ignore: cast_nullable_to_non_nullable
as int?,progress: freezed == progress ? _self.progress : progress // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}


}

/// @nodoc


class AppUpdateVerifying extends AppUpdateState {
  const AppUpdateVerifying({required this.release, required this.filePath}): super._();
  

 final  AppUpdateRelease release;
 final  String filePath;

/// Create a copy of AppUpdateState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppUpdateVerifyingCopyWith<AppUpdateVerifying> get copyWith => _$AppUpdateVerifyingCopyWithImpl<AppUpdateVerifying>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AppUpdateVerifying&&(identical(other.release, release) || other.release == release)&&(identical(other.filePath, filePath) || other.filePath == filePath));
}


@override
int get hashCode {
    return Object.hash(runtimeType,release,filePath);
}

@override
String toString() {
    return 'AppUpdateState.verifying(release: $release, filePath: $filePath)';
}


}

/// @nodoc
abstract mixin class $AppUpdateVerifyingCopyWith<$Res> implements $AppUpdateStateCopyWith<$Res> {
  factory $AppUpdateVerifyingCopyWith(AppUpdateVerifying value, $Res Function(AppUpdateVerifying) _then) = _$AppUpdateVerifyingCopyWithImpl;
@useResult
$Res call({
 AppUpdateRelease release, String filePath
});




}
/// @nodoc
class _$AppUpdateVerifyingCopyWithImpl<$Res>
    implements $AppUpdateVerifyingCopyWith<$Res> {
  _$AppUpdateVerifyingCopyWithImpl(this._self, this._then);

  final AppUpdateVerifying _self;
  final $Res Function(AppUpdateVerifying) _then;

/// Create a copy of AppUpdateState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? release = null,Object? filePath = null,}) {
  return _then(AppUpdateVerifying(
release: null == release ? _self.release : release // ignore: cast_nullable_to_non_nullable
as AppUpdateRelease,filePath: null == filePath ? _self.filePath : filePath // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class AppUpdateReadyToInstall extends AppUpdateState {
  const AppUpdateReadyToInstall({required this.release, required this.filePath, required this.sha256}): super._();
  

 final  AppUpdateRelease release;
 final  String filePath;
 final  String sha256;

/// Create a copy of AppUpdateState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppUpdateReadyToInstallCopyWith<AppUpdateReadyToInstall> get copyWith => _$AppUpdateReadyToInstallCopyWithImpl<AppUpdateReadyToInstall>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AppUpdateReadyToInstall&&(identical(other.release, release) || other.release == release)&&(identical(other.filePath, filePath) || other.filePath == filePath)&&(identical(other.sha256, sha256) || other.sha256 == sha256));
}


@override
int get hashCode {
    return Object.hash(runtimeType,release,filePath,sha256);
}

@override
String toString() {
    return 'AppUpdateState.readyToInstall(release: $release, filePath: $filePath, sha256: $sha256)';
}


}

/// @nodoc
abstract mixin class $AppUpdateReadyToInstallCopyWith<$Res> implements $AppUpdateStateCopyWith<$Res> {
  factory $AppUpdateReadyToInstallCopyWith(AppUpdateReadyToInstall value, $Res Function(AppUpdateReadyToInstall) _then) = _$AppUpdateReadyToInstallCopyWithImpl;
@useResult
$Res call({
 AppUpdateRelease release, String filePath, String sha256
});




}
/// @nodoc
class _$AppUpdateReadyToInstallCopyWithImpl<$Res>
    implements $AppUpdateReadyToInstallCopyWith<$Res> {
  _$AppUpdateReadyToInstallCopyWithImpl(this._self, this._then);

  final AppUpdateReadyToInstall _self;
  final $Res Function(AppUpdateReadyToInstall) _then;

/// Create a copy of AppUpdateState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? release = null,Object? filePath = null,Object? sha256 = null,}) {
  return _then(AppUpdateReadyToInstall(
release: null == release ? _self.release : release // ignore: cast_nullable_to_non_nullable
as AppUpdateRelease,filePath: null == filePath ? _self.filePath : filePath // ignore: cast_nullable_to_non_nullable
as String,sha256: null == sha256 ? _self.sha256 : sha256 // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class AppUpdateError extends AppUpdateState {
  const AppUpdateError({required this.kind, required this.message, this.lastCheckedAt, this.release}): super._();
  

 final  AppUpdateErrorKind kind;
 final  String message;
 final  DateTime? lastCheckedAt;
 final  AppUpdateRelease? release;

/// Create a copy of AppUpdateState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppUpdateErrorCopyWith<AppUpdateError> get copyWith => _$AppUpdateErrorCopyWithImpl<AppUpdateError>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AppUpdateError&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.message, message) || other.message == message)&&(identical(other.lastCheckedAt, lastCheckedAt) || other.lastCheckedAt == lastCheckedAt)&&(identical(other.release, release) || other.release == release));
}


@override
int get hashCode {
    return Object.hash(runtimeType,kind,message,lastCheckedAt,release);
}

@override
String toString() {
    return 'AppUpdateState.error(kind: $kind, message: $message, lastCheckedAt: $lastCheckedAt, release: $release)';
}


}

/// @nodoc
abstract mixin class $AppUpdateErrorCopyWith<$Res> implements $AppUpdateStateCopyWith<$Res> {
  factory $AppUpdateErrorCopyWith(AppUpdateError value, $Res Function(AppUpdateError) _then) = _$AppUpdateErrorCopyWithImpl;
@useResult
$Res call({
 AppUpdateErrorKind kind, String message, DateTime? lastCheckedAt, AppUpdateRelease? release
});




}
/// @nodoc
class _$AppUpdateErrorCopyWithImpl<$Res>
    implements $AppUpdateErrorCopyWith<$Res> {
  _$AppUpdateErrorCopyWithImpl(this._self, this._then);

  final AppUpdateError _self;
  final $Res Function(AppUpdateError) _then;

/// Create a copy of AppUpdateState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? message = null,Object? lastCheckedAt = freezed,Object? release = freezed,}) {
  return _then(AppUpdateError(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as AppUpdateErrorKind,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,lastCheckedAt: freezed == lastCheckedAt ? _self.lastCheckedAt : lastCheckedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,release: freezed == release ? _self.release : release // ignore: cast_nullable_to_non_nullable
as AppUpdateRelease?,
  ));
}


}

// dart format on
