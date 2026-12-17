// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sync_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SyncState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SyncState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SyncState()';
}


}

/// @nodoc
class $SyncStateCopyWith<$Res>  {
$SyncStateCopyWith(SyncState _, $Res Function(SyncState) __);
}


/// Adds pattern-matching-related methods to [SyncState].
extension SyncStatePatterns on SyncState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( SyncNotConfigured value)?  notConfigured,TResult Function( SyncSignedOut value)?  signedOut,TResult Function( SyncIdle value)?  idle,TResult Function( SyncSyncing value)?  syncing,TResult Function( SyncOffline value)?  offline,TResult Function( SyncError value)?  error,TResult Function( SyncCloudUnavailable value)?  cloudUnavailable,required TResult orElse(),}){
final _that = this;
switch (_that) {
case SyncNotConfigured() when notConfigured != null:
return notConfigured(_that);case SyncSignedOut() when signedOut != null:
return signedOut(_that);case SyncIdle() when idle != null:
return idle(_that);case SyncSyncing() when syncing != null:
return syncing(_that);case SyncOffline() when offline != null:
return offline(_that);case SyncError() when error != null:
return error(_that);case SyncCloudUnavailable() when cloudUnavailable != null:
return cloudUnavailable(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( SyncNotConfigured value)  notConfigured,required TResult Function( SyncSignedOut value)  signedOut,required TResult Function( SyncIdle value)  idle,required TResult Function( SyncSyncing value)  syncing,required TResult Function( SyncOffline value)  offline,required TResult Function( SyncError value)  error,required TResult Function( SyncCloudUnavailable value)  cloudUnavailable,}){
final _that = this;
switch (_that) {
case SyncNotConfigured():
return notConfigured(_that);case SyncSignedOut():
return signedOut(_that);case SyncIdle():
return idle(_that);case SyncSyncing():
return syncing(_that);case SyncOffline():
return offline(_that);case SyncError():
return error(_that);case SyncCloudUnavailable():
return cloudUnavailable(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( SyncNotConfigured value)?  notConfigured,TResult? Function( SyncSignedOut value)?  signedOut,TResult? Function( SyncIdle value)?  idle,TResult? Function( SyncSyncing value)?  syncing,TResult? Function( SyncOffline value)?  offline,TResult? Function( SyncError value)?  error,TResult? Function( SyncCloudUnavailable value)?  cloudUnavailable,}){
final _that = this;
switch (_that) {
case SyncNotConfigured() when notConfigured != null:
return notConfigured(_that);case SyncSignedOut() when signedOut != null:
return signedOut(_that);case SyncIdle() when idle != null:
return idle(_that);case SyncSyncing() when syncing != null:
return syncing(_that);case SyncOffline() when offline != null:
return offline(_that);case SyncError() when error != null:
return error(_that);case SyncCloudUnavailable() when cloudUnavailable != null:
return cloudUnavailable(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  notConfigured,TResult Function()?  signedOut,TResult Function( String email,  DateTime? lastSyncedAt)?  idle,TResult Function( String email,  DateTime? lastSyncedAt)?  syncing,TResult Function( String email,  DateTime? lastSyncedAt)?  offline,TResult Function( String email,  String message,  DateTime? lastSyncedAt)?  error,TResult Function( String email,  DateTime? lastSyncedAt)?  cloudUnavailable,required TResult orElse(),}) {final _that = this;
switch (_that) {
case SyncNotConfigured() when notConfigured != null:
return notConfigured();case SyncSignedOut() when signedOut != null:
return signedOut();case SyncIdle() when idle != null:
return idle(_that.email,_that.lastSyncedAt);case SyncSyncing() when syncing != null:
return syncing(_that.email,_that.lastSyncedAt);case SyncOffline() when offline != null:
return offline(_that.email,_that.lastSyncedAt);case SyncError() when error != null:
return error(_that.email,_that.message,_that.lastSyncedAt);case SyncCloudUnavailable() when cloudUnavailable != null:
return cloudUnavailable(_that.email,_that.lastSyncedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  notConfigured,required TResult Function()  signedOut,required TResult Function( String email,  DateTime? lastSyncedAt)  idle,required TResult Function( String email,  DateTime? lastSyncedAt)  syncing,required TResult Function( String email,  DateTime? lastSyncedAt)  offline,required TResult Function( String email,  String message,  DateTime? lastSyncedAt)  error,required TResult Function( String email,  DateTime? lastSyncedAt)  cloudUnavailable,}) {final _that = this;
switch (_that) {
case SyncNotConfigured():
return notConfigured();case SyncSignedOut():
return signedOut();case SyncIdle():
return idle(_that.email,_that.lastSyncedAt);case SyncSyncing():
return syncing(_that.email,_that.lastSyncedAt);case SyncOffline():
return offline(_that.email,_that.lastSyncedAt);case SyncError():
return error(_that.email,_that.message,_that.lastSyncedAt);case SyncCloudUnavailable():
return cloudUnavailable(_that.email,_that.lastSyncedAt);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  notConfigured,TResult? Function()?  signedOut,TResult? Function( String email,  DateTime? lastSyncedAt)?  idle,TResult? Function( String email,  DateTime? lastSyncedAt)?  syncing,TResult? Function( String email,  DateTime? lastSyncedAt)?  offline,TResult? Function( String email,  String message,  DateTime? lastSyncedAt)?  error,TResult? Function( String email,  DateTime? lastSyncedAt)?  cloudUnavailable,}) {final _that = this;
switch (_that) {
case SyncNotConfigured() when notConfigured != null:
return notConfigured();case SyncSignedOut() when signedOut != null:
return signedOut();case SyncIdle() when idle != null:
return idle(_that.email,_that.lastSyncedAt);case SyncSyncing() when syncing != null:
return syncing(_that.email,_that.lastSyncedAt);case SyncOffline() when offline != null:
return offline(_that.email,_that.lastSyncedAt);case SyncError() when error != null:
return error(_that.email,_that.message,_that.lastSyncedAt);case SyncCloudUnavailable() when cloudUnavailable != null:
return cloudUnavailable(_that.email,_that.lastSyncedAt);case _:
  return null;

}
}

}

/// @nodoc


class SyncNotConfigured extends SyncState {
  const SyncNotConfigured(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SyncNotConfigured);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SyncState.notConfigured()';
}


}




/// @nodoc


class SyncSignedOut extends SyncState {
  const SyncSignedOut(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SyncSignedOut);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SyncState.signedOut()';
}


}




/// @nodoc


class SyncIdle extends SyncState {
  const SyncIdle({required this.email, this.lastSyncedAt}): super._();
  

 final  String email;
 final  DateTime? lastSyncedAt;

/// Create a copy of SyncState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SyncIdleCopyWith<SyncIdle> get copyWith => _$SyncIdleCopyWithImpl<SyncIdle>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SyncIdle&&(identical(other.email, email) || other.email == email)&&(identical(other.lastSyncedAt, lastSyncedAt) || other.lastSyncedAt == lastSyncedAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,email,lastSyncedAt);
}

@override
String toString() {
    return 'SyncState.idle(email: $email, lastSyncedAt: $lastSyncedAt)';
}


}

/// @nodoc
abstract mixin class $SyncIdleCopyWith<$Res> implements $SyncStateCopyWith<$Res> {
  factory $SyncIdleCopyWith(SyncIdle value, $Res Function(SyncIdle) _then) = _$SyncIdleCopyWithImpl;
@useResult
$Res call({
 String email, DateTime? lastSyncedAt
});




}
/// @nodoc
class _$SyncIdleCopyWithImpl<$Res>
    implements $SyncIdleCopyWith<$Res> {
  _$SyncIdleCopyWithImpl(this._self, this._then);

  final SyncIdle _self;
  final $Res Function(SyncIdle) _then;

/// Create a copy of SyncState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? email = null,Object? lastSyncedAt = freezed,}) {
  return _then(SyncIdle(
email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,lastSyncedAt: freezed == lastSyncedAt ? _self.lastSyncedAt : lastSyncedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

/// @nodoc


class SyncSyncing extends SyncState {
  const SyncSyncing({required this.email, this.lastSyncedAt}): super._();
  

 final  String email;
 final  DateTime? lastSyncedAt;

/// Create a copy of SyncState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SyncSyncingCopyWith<SyncSyncing> get copyWith => _$SyncSyncingCopyWithImpl<SyncSyncing>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SyncSyncing&&(identical(other.email, email) || other.email == email)&&(identical(other.lastSyncedAt, lastSyncedAt) || other.lastSyncedAt == lastSyncedAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,email,lastSyncedAt);
}

@override
String toString() {
    return 'SyncState.syncing(email: $email, lastSyncedAt: $lastSyncedAt)';
}


}

/// @nodoc
abstract mixin class $SyncSyncingCopyWith<$Res> implements $SyncStateCopyWith<$Res> {
  factory $SyncSyncingCopyWith(SyncSyncing value, $Res Function(SyncSyncing) _then) = _$SyncSyncingCopyWithImpl;
@useResult
$Res call({
 String email, DateTime? lastSyncedAt
});




}
/// @nodoc
class _$SyncSyncingCopyWithImpl<$Res>
    implements $SyncSyncingCopyWith<$Res> {
  _$SyncSyncingCopyWithImpl(this._self, this._then);

  final SyncSyncing _self;
  final $Res Function(SyncSyncing) _then;

/// Create a copy of SyncState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? email = null,Object? lastSyncedAt = freezed,}) {
  return _then(SyncSyncing(
email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,lastSyncedAt: freezed == lastSyncedAt ? _self.lastSyncedAt : lastSyncedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

/// @nodoc


class SyncOffline extends SyncState {
  const SyncOffline({required this.email, this.lastSyncedAt}): super._();
  

 final  String email;
 final  DateTime? lastSyncedAt;

/// Create a copy of SyncState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SyncOfflineCopyWith<SyncOffline> get copyWith => _$SyncOfflineCopyWithImpl<SyncOffline>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SyncOffline&&(identical(other.email, email) || other.email == email)&&(identical(other.lastSyncedAt, lastSyncedAt) || other.lastSyncedAt == lastSyncedAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,email,lastSyncedAt);
}

@override
String toString() {
    return 'SyncState.offline(email: $email, lastSyncedAt: $lastSyncedAt)';
}


}

/// @nodoc
abstract mixin class $SyncOfflineCopyWith<$Res> implements $SyncStateCopyWith<$Res> {
  factory $SyncOfflineCopyWith(SyncOffline value, $Res Function(SyncOffline) _then) = _$SyncOfflineCopyWithImpl;
@useResult
$Res call({
 String email, DateTime? lastSyncedAt
});




}
/// @nodoc
class _$SyncOfflineCopyWithImpl<$Res>
    implements $SyncOfflineCopyWith<$Res> {
  _$SyncOfflineCopyWithImpl(this._self, this._then);

  final SyncOffline _self;
  final $Res Function(SyncOffline) _then;

/// Create a copy of SyncState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? email = null,Object? lastSyncedAt = freezed,}) {
  return _then(SyncOffline(
email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,lastSyncedAt: freezed == lastSyncedAt ? _self.lastSyncedAt : lastSyncedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

/// @nodoc


class SyncError extends SyncState {
  const SyncError({required this.email, required this.message, this.lastSyncedAt}): super._();
  

 final  String email;
 final  String message;
 final  DateTime? lastSyncedAt;

/// Create a copy of SyncState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SyncErrorCopyWith<SyncError> get copyWith => _$SyncErrorCopyWithImpl<SyncError>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SyncError&&(identical(other.email, email) || other.email == email)&&(identical(other.message, message) || other.message == message)&&(identical(other.lastSyncedAt, lastSyncedAt) || other.lastSyncedAt == lastSyncedAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,email,message,lastSyncedAt);
}

@override
String toString() {
    return 'SyncState.error(email: $email, message: $message, lastSyncedAt: $lastSyncedAt)';
}


}

/// @nodoc
abstract mixin class $SyncErrorCopyWith<$Res> implements $SyncStateCopyWith<$Res> {
  factory $SyncErrorCopyWith(SyncError value, $Res Function(SyncError) _then) = _$SyncErrorCopyWithImpl;
@useResult
$Res call({
 String email, String message, DateTime? lastSyncedAt
});




}
/// @nodoc
class _$SyncErrorCopyWithImpl<$Res>
    implements $SyncErrorCopyWith<$Res> {
  _$SyncErrorCopyWithImpl(this._self, this._then);

  final SyncError _self;
  final $Res Function(SyncError) _then;

/// Create a copy of SyncState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? email = null,Object? message = null,Object? lastSyncedAt = freezed,}) {
  return _then(SyncError(
email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,lastSyncedAt: freezed == lastSyncedAt ? _self.lastSyncedAt : lastSyncedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

/// @nodoc


class SyncCloudUnavailable extends SyncState {
  const SyncCloudUnavailable({required this.email, this.lastSyncedAt}): super._();
  

 final  String email;
 final  DateTime? lastSyncedAt;

/// Create a copy of SyncState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SyncCloudUnavailableCopyWith<SyncCloudUnavailable> get copyWith => _$SyncCloudUnavailableCopyWithImpl<SyncCloudUnavailable>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SyncCloudUnavailable&&(identical(other.email, email) || other.email == email)&&(identical(other.lastSyncedAt, lastSyncedAt) || other.lastSyncedAt == lastSyncedAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,email,lastSyncedAt);
}

@override
String toString() {
    return 'SyncState.cloudUnavailable(email: $email, lastSyncedAt: $lastSyncedAt)';
}


}

/// @nodoc
abstract mixin class $SyncCloudUnavailableCopyWith<$Res> implements $SyncStateCopyWith<$Res> {
  factory $SyncCloudUnavailableCopyWith(SyncCloudUnavailable value, $Res Function(SyncCloudUnavailable) _then) = _$SyncCloudUnavailableCopyWithImpl;
@useResult
$Res call({
 String email, DateTime? lastSyncedAt
});




}
/// @nodoc
class _$SyncCloudUnavailableCopyWithImpl<$Res>
    implements $SyncCloudUnavailableCopyWith<$Res> {
  _$SyncCloudUnavailableCopyWithImpl(this._self, this._then);

  final SyncCloudUnavailable _self;
  final $Res Function(SyncCloudUnavailable) _then;

/// Create a copy of SyncState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? email = null,Object? lastSyncedAt = freezed,}) {
  return _then(SyncCloudUnavailable(
email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,lastSyncedAt: freezed == lastSyncedAt ? _self.lastSyncedAt : lastSyncedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
