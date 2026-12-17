// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'account.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Account {

/// uuid v4, generated on the client.
 String get id;/// null while signed out; backfilled on first Supabase sign-in (§3.1).
 String? get userId; String get platformId;/// Display name, e.g. "工作号"; unique within a platform.
 String get label;/// Synced note; must never contain passwords.
 String? get note;/// Local WKWebsiteDataStore identifier (uuid). Never synced.
 String get sessionKey;/// Last successful read. Local only.
 DateTime? get lastReadAt;/// Local only.
 ReadStatus get readStatus;/// Last local modification (set even when offline).
 DateTime get localUpdatedAt;/// Server `updated_at`; null until first synced (§5).
 DateTime? get serverUpdatedAt;
/// Create a copy of Account
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountCopyWith<Account> get copyWith => _$AccountCopyWithImpl<Account>(this as Account, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Account;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Account&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.userId, _this.userId) || other.userId == _this.userId)&&(identical(other.platformId, _this.platformId) || other.platformId == _this.platformId)&&(identical(other.label, _this.label) || other.label == _this.label)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.sessionKey, _this.sessionKey) || other.sessionKey == _this.sessionKey)&&(identical(other.lastReadAt, _this.lastReadAt) || other.lastReadAt == _this.lastReadAt)&&(identical(other.readStatus, _this.readStatus) || other.readStatus == _this.readStatus)&&(identical(other.localUpdatedAt, _this.localUpdatedAt) || other.localUpdatedAt == _this.localUpdatedAt)&&(identical(other.serverUpdatedAt, _this.serverUpdatedAt) || other.serverUpdatedAt == _this.serverUpdatedAt));
}


@override
int get hashCode {
  final _this = this as Account;
  return Object.hash(runtimeType,_this.id,_this.userId,_this.platformId,_this.label,_this.note,_this.sessionKey,_this.lastReadAt,_this.readStatus,_this.localUpdatedAt,_this.serverUpdatedAt);
}

@override
String toString() {
  final _this = this as Account;
  return 'Account(id: ${_this.id}, userId: ${_this.userId}, platformId: ${_this.platformId}, label: ${_this.label}, note: ${_this.note}, sessionKey: ${_this.sessionKey}, lastReadAt: ${_this.lastReadAt}, readStatus: ${_this.readStatus}, localUpdatedAt: ${_this.localUpdatedAt}, serverUpdatedAt: ${_this.serverUpdatedAt})';
}


}

/// @nodoc
abstract mixin class $AccountCopyWith<$Res>  {
  factory $AccountCopyWith(Account value, $Res Function(Account) _then) = _$AccountCopyWithImpl;
@useResult
$Res call({
 String id, String? userId, String platformId, String label, String? note, String sessionKey, DateTime? lastReadAt, ReadStatus readStatus, DateTime localUpdatedAt, DateTime? serverUpdatedAt
});




}
/// @nodoc
class _$AccountCopyWithImpl<$Res>
    implements $AccountCopyWith<$Res> {
  _$AccountCopyWithImpl(this._self, this._then);

  final Account _self;
  final $Res Function(Account) _then;

/// Create a copy of Account
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? userId = freezed,Object? platformId = null,Object? label = null,Object? note = freezed,Object? sessionKey = null,Object? lastReadAt = freezed,Object? readStatus = null,Object? localUpdatedAt = null,Object? serverUpdatedAt = freezed,}) {
  return _then(Account(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String?,platformId: null == platformId ? _self.platformId : platformId // ignore: cast_nullable_to_non_nullable
as String,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,sessionKey: null == sessionKey ? _self.sessionKey : sessionKey // ignore: cast_nullable_to_non_nullable
as String,lastReadAt: freezed == lastReadAt ? _self.lastReadAt : lastReadAt // ignore: cast_nullable_to_non_nullable
as DateTime?,readStatus: null == readStatus ? _self.readStatus : readStatus // ignore: cast_nullable_to_non_nullable
as ReadStatus,localUpdatedAt: null == localUpdatedAt ? _self.localUpdatedAt : localUpdatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,serverUpdatedAt: freezed == serverUpdatedAt ? _self.serverUpdatedAt : serverUpdatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [Account].
extension AccountPatterns on Account {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Account value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Account() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Account value)  $default,){
final _that = this;
switch (_that) {
case _Account():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Account value)?  $default,){
final _that = this;
switch (_that) {
case _Account() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String? userId,  String platformId,  String label,  String? note,  String sessionKey,  DateTime? lastReadAt,  ReadStatus readStatus,  DateTime localUpdatedAt,  DateTime? serverUpdatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Account() when $default != null:
return $default(_that.id,_that.userId,_that.platformId,_that.label,_that.note,_that.sessionKey,_that.lastReadAt,_that.readStatus,_that.localUpdatedAt,_that.serverUpdatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String? userId,  String platformId,  String label,  String? note,  String sessionKey,  DateTime? lastReadAt,  ReadStatus readStatus,  DateTime localUpdatedAt,  DateTime? serverUpdatedAt)  $default,) {final _that = this;
switch (_that) {
case _Account():
return $default(_that.id,_that.userId,_that.platformId,_that.label,_that.note,_that.sessionKey,_that.lastReadAt,_that.readStatus,_that.localUpdatedAt,_that.serverUpdatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String? userId,  String platformId,  String label,  String? note,  String sessionKey,  DateTime? lastReadAt,  ReadStatus readStatus,  DateTime localUpdatedAt,  DateTime? serverUpdatedAt)?  $default,) {final _that = this;
switch (_that) {
case _Account() when $default != null:
return $default(_that.id,_that.userId,_that.platformId,_that.label,_that.note,_that.sessionKey,_that.lastReadAt,_that.readStatus,_that.localUpdatedAt,_that.serverUpdatedAt);case _:
  return null;

}
}

}

/// @nodoc


class _Account implements Account {
  const _Account({required this.id, this.userId, required this.platformId, required this.label, this.note, required this.sessionKey, this.lastReadAt, this.readStatus = ReadStatus.never, required this.localUpdatedAt, this.serverUpdatedAt});
  

/// uuid v4, generated on the client.
@override final  String id;
/// null while signed out; backfilled on first Supabase sign-in (§3.1).
@override final  String? userId;
@override final  String platformId;
/// Display name, e.g. "工作号"; unique within a platform.
@override final  String label;
/// Synced note; must never contain passwords.
@override final  String? note;
/// Local WKWebsiteDataStore identifier (uuid). Never synced.
@override final  String sessionKey;
/// Last successful read. Local only.
@override final  DateTime? lastReadAt;
/// Local only.
@override@JsonKey() final  ReadStatus readStatus;
/// Last local modification (set even when offline).
@override final  DateTime localUpdatedAt;
/// Server `updated_at`; null until first synced (§5).
@override final  DateTime? serverUpdatedAt;

/// Create a copy of Account
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountCopyWith<_Account> get copyWith => __$AccountCopyWithImpl<_Account>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Account&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.platformId, platformId) || other.platformId == platformId)&&(identical(other.label, label) || other.label == label)&&(identical(other.note, note) || other.note == note)&&(identical(other.sessionKey, sessionKey) || other.sessionKey == sessionKey)&&(identical(other.lastReadAt, lastReadAt) || other.lastReadAt == lastReadAt)&&(identical(other.readStatus, readStatus) || other.readStatus == readStatus)&&(identical(other.localUpdatedAt, localUpdatedAt) || other.localUpdatedAt == localUpdatedAt)&&(identical(other.serverUpdatedAt, serverUpdatedAt) || other.serverUpdatedAt == serverUpdatedAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,userId,platformId,label,note,sessionKey,lastReadAt,readStatus,localUpdatedAt,serverUpdatedAt);
}

@override
String toString() {
    return 'Account(id: $id, userId: $userId, platformId: $platformId, label: $label, note: $note, sessionKey: $sessionKey, lastReadAt: $lastReadAt, readStatus: $readStatus, localUpdatedAt: $localUpdatedAt, serverUpdatedAt: $serverUpdatedAt)';
}


}

/// @nodoc
abstract mixin class _$AccountCopyWith<$Res> implements $AccountCopyWith<$Res> {
  factory _$AccountCopyWith(_Account value, $Res Function(_Account) _then) = __$AccountCopyWithImpl;
@override @useResult
$Res call({
 String id, String? userId, String platformId, String label, String? note, String sessionKey, DateTime? lastReadAt, ReadStatus readStatus, DateTime localUpdatedAt, DateTime? serverUpdatedAt
});




}
/// @nodoc
class __$AccountCopyWithImpl<$Res>
    implements _$AccountCopyWith<$Res> {
  __$AccountCopyWithImpl(this._self, this._then);

  final _Account _self;
  final $Res Function(_Account) _then;

/// Create a copy of Account
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? userId = freezed,Object? platformId = null,Object? label = null,Object? note = freezed,Object? sessionKey = null,Object? lastReadAt = freezed,Object? readStatus = null,Object? localUpdatedAt = null,Object? serverUpdatedAt = freezed,}) {
  return _then(_Account(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String?,platformId: null == platformId ? _self.platformId : platformId // ignore: cast_nullable_to_non_nullable
as String,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,sessionKey: null == sessionKey ? _self.sessionKey : sessionKey // ignore: cast_nullable_to_non_nullable
as String,lastReadAt: freezed == lastReadAt ? _self.lastReadAt : lastReadAt // ignore: cast_nullable_to_non_nullable
as DateTime?,readStatus: null == readStatus ? _self.readStatus : readStatus // ignore: cast_nullable_to_non_nullable
as ReadStatus,localUpdatedAt: null == localUpdatedAt ? _self.localUpdatedAt : localUpdatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,serverUpdatedAt: freezed == serverUpdatedAt ? _self.serverUpdatedAt : serverUpdatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
