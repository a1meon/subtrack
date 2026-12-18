// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'subscription.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Subscription {

/// uuid v4.
 String get id;/// null while signed out; backfilled with the current user on first
/// Supabase sign-in, before upload (§3.1).
 String? get userId; String get accountId;/// Plan name, e.g. "Plus".
 String get planName;/// Price in the currency's minor unit; null = unknown.
 int? get priceMinor;/// ISO 4217; null exactly when [priceMinor] is null.
 String? get currency; BillingCycle get cycle;/// Billing anchor (first charge date).
 LocalDate get anchorDate;/// Next due date (calendar date only).
 LocalDate get nextDueDate; bool get autoRenew; SubscriptionStatus get status; DataSource get source;/// V2: true for perk/bundled memberships (e.g. 88VIP); excluded from
/// monthly spend totals while keeping due-date reminders (§3.2).
 bool get isBundled;/// V2: optional parent bundle name (max 100 chars, e.g. "88VIP").
 String? get bundledWith;/// V2: true for plans with no fixed expiry date (e.g. VPN expire=0 or
/// DeepSeek prepaid balance); excluded from due rollover/expiry (§3.2).
 bool get noExpiry;/// V2: optional quota measurement unit (`bytes`, `balanceMinor`, `credits`).
 QuotaUnit? get quotaUnit;/// V2: optional non-negative consumed quota in [quotaUnit].
 int? get quotaUsed;/// V2: optional non-negative total/remaining quota capacity in [quotaUnit].
 int? get quotaTotal;/// V2: 3-letter ISO 4217 currency; non-null iff [quotaUnit] == balanceMinor.
 String? get quotaCurrency;/// Fields edited by the user (planName / priceMinor / nextDueDate …);
/// reader results never overwrite them silently.
 Set<String> get manualFields;/// null = use device-wide settings; e.g. `[3, 1, 0]` (0 = due day).
 List<int>? get reminderOffsets; String? get note;/// Last local modification (set even when offline).
 DateTime get localUpdatedAt;/// Server `updated_at`; null until first synced. Sync cursors and
/// conflict resolution use only this (§5).
 DateTime? get serverUpdatedAt;/// Soft delete.
 DateTime? get deletedAt;
/// Create a copy of Subscription
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SubscriptionCopyWith<Subscription> get copyWith => _$SubscriptionCopyWithImpl<Subscription>(this as Subscription, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Subscription;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Subscription&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.userId, _this.userId) || other.userId == _this.userId)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.planName, _this.planName) || other.planName == _this.planName)&&(identical(other.priceMinor, _this.priceMinor) || other.priceMinor == _this.priceMinor)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.cycle, _this.cycle) || other.cycle == _this.cycle)&&(identical(other.anchorDate, _this.anchorDate) || other.anchorDate == _this.anchorDate)&&(identical(other.nextDueDate, _this.nextDueDate) || other.nextDueDate == _this.nextDueDate)&&(identical(other.autoRenew, _this.autoRenew) || other.autoRenew == _this.autoRenew)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.source, _this.source) || other.source == _this.source)&&(identical(other.isBundled, _this.isBundled) || other.isBundled == _this.isBundled)&&(identical(other.bundledWith, _this.bundledWith) || other.bundledWith == _this.bundledWith)&&(identical(other.noExpiry, _this.noExpiry) || other.noExpiry == _this.noExpiry)&&(identical(other.quotaUnit, _this.quotaUnit) || other.quotaUnit == _this.quotaUnit)&&(identical(other.quotaUsed, _this.quotaUsed) || other.quotaUsed == _this.quotaUsed)&&(identical(other.quotaTotal, _this.quotaTotal) || other.quotaTotal == _this.quotaTotal)&&(identical(other.quotaCurrency, _this.quotaCurrency) || other.quotaCurrency == _this.quotaCurrency)&&const DeepCollectionEquality().equals(other.manualFields, _this.manualFields)&&const DeepCollectionEquality().equals(other.reminderOffsets, _this.reminderOffsets)&&(identical(other.note, _this.note) || other.note == _this.note)&&(identical(other.localUpdatedAt, _this.localUpdatedAt) || other.localUpdatedAt == _this.localUpdatedAt)&&(identical(other.serverUpdatedAt, _this.serverUpdatedAt) || other.serverUpdatedAt == _this.serverUpdatedAt)&&(identical(other.deletedAt, _this.deletedAt) || other.deletedAt == _this.deletedAt));
}


@override
int get hashCode {
  final _this = this as Subscription;
  return Object.hashAll([runtimeType,_this.id,_this.userId,_this.accountId,_this.planName,_this.priceMinor,_this.currency,_this.cycle,_this.anchorDate,_this.nextDueDate,_this.autoRenew,_this.status,_this.source,_this.isBundled,_this.bundledWith,_this.noExpiry,_this.quotaUnit,_this.quotaUsed,_this.quotaTotal,_this.quotaCurrency,const DeepCollectionEquality().hash(_this.manualFields),const DeepCollectionEquality().hash(_this.reminderOffsets),_this.note,_this.localUpdatedAt,_this.serverUpdatedAt,_this.deletedAt]);
}

@override
String toString() {
  final _this = this as Subscription;
  return 'Subscription(id: ${_this.id}, userId: ${_this.userId}, accountId: ${_this.accountId}, planName: ${_this.planName}, priceMinor: ${_this.priceMinor}, currency: ${_this.currency}, cycle: ${_this.cycle}, anchorDate: ${_this.anchorDate}, nextDueDate: ${_this.nextDueDate}, autoRenew: ${_this.autoRenew}, status: ${_this.status}, source: ${_this.source}, isBundled: ${_this.isBundled}, bundledWith: ${_this.bundledWith}, noExpiry: ${_this.noExpiry}, quotaUnit: ${_this.quotaUnit}, quotaUsed: ${_this.quotaUsed}, quotaTotal: ${_this.quotaTotal}, quotaCurrency: ${_this.quotaCurrency}, manualFields: ${_this.manualFields}, reminderOffsets: ${_this.reminderOffsets}, note: ${_this.note}, localUpdatedAt: ${_this.localUpdatedAt}, serverUpdatedAt: ${_this.serverUpdatedAt}, deletedAt: ${_this.deletedAt})';
}


}

/// @nodoc
abstract mixin class $SubscriptionCopyWith<$Res>  {
  factory $SubscriptionCopyWith(Subscription value, $Res Function(Subscription) _then) = _$SubscriptionCopyWithImpl;
@useResult
$Res call({
 String id, String? userId, String accountId, String planName, int? priceMinor, String? currency, BillingCycle cycle, LocalDate anchorDate, LocalDate nextDueDate, bool autoRenew, SubscriptionStatus status, DataSource source, bool isBundled, String? bundledWith, bool noExpiry, QuotaUnit? quotaUnit, int? quotaUsed, int? quotaTotal, String? quotaCurrency, Set<String> manualFields, List<int>? reminderOffsets, String? note, DateTime localUpdatedAt, DateTime? serverUpdatedAt, DateTime? deletedAt
});


$BillingCycleCopyWith<$Res> get cycle;

}
/// @nodoc
class _$SubscriptionCopyWithImpl<$Res>
    implements $SubscriptionCopyWith<$Res> {
  _$SubscriptionCopyWithImpl(this._self, this._then);

  final Subscription _self;
  final $Res Function(Subscription) _then;

/// Create a copy of Subscription
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? userId = freezed,Object? accountId = null,Object? planName = null,Object? priceMinor = freezed,Object? currency = freezed,Object? cycle = null,Object? anchorDate = null,Object? nextDueDate = null,Object? autoRenew = null,Object? status = null,Object? source = null,Object? isBundled = null,Object? bundledWith = freezed,Object? noExpiry = null,Object? quotaUnit = freezed,Object? quotaUsed = freezed,Object? quotaTotal = freezed,Object? quotaCurrency = freezed,Object? manualFields = null,Object? reminderOffsets = freezed,Object? note = freezed,Object? localUpdatedAt = null,Object? serverUpdatedAt = freezed,Object? deletedAt = freezed,}) {
  return _then(Subscription(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String?,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,planName: null == planName ? _self.planName : planName // ignore: cast_nullable_to_non_nullable
as String,priceMinor: freezed == priceMinor ? _self.priceMinor : priceMinor // ignore: cast_nullable_to_non_nullable
as int?,currency: freezed == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String?,cycle: null == cycle ? _self.cycle : cycle // ignore: cast_nullable_to_non_nullable
as BillingCycle,anchorDate: null == anchorDate ? _self.anchorDate : anchorDate // ignore: cast_nullable_to_non_nullable
as LocalDate,nextDueDate: null == nextDueDate ? _self.nextDueDate : nextDueDate // ignore: cast_nullable_to_non_nullable
as LocalDate,autoRenew: null == autoRenew ? _self.autoRenew : autoRenew // ignore: cast_nullable_to_non_nullable
as bool,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as SubscriptionStatus,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DataSource,isBundled: null == isBundled ? _self.isBundled : isBundled // ignore: cast_nullable_to_non_nullable
as bool,bundledWith: freezed == bundledWith ? _self.bundledWith : bundledWith // ignore: cast_nullable_to_non_nullable
as String?,noExpiry: null == noExpiry ? _self.noExpiry : noExpiry // ignore: cast_nullable_to_non_nullable
as bool,quotaUnit: freezed == quotaUnit ? _self.quotaUnit : quotaUnit // ignore: cast_nullable_to_non_nullable
as QuotaUnit?,quotaUsed: freezed == quotaUsed ? _self.quotaUsed : quotaUsed // ignore: cast_nullable_to_non_nullable
as int?,quotaTotal: freezed == quotaTotal ? _self.quotaTotal : quotaTotal // ignore: cast_nullable_to_non_nullable
as int?,quotaCurrency: freezed == quotaCurrency ? _self.quotaCurrency : quotaCurrency // ignore: cast_nullable_to_non_nullable
as String?,manualFields: null == manualFields ? _self.manualFields : manualFields // ignore: cast_nullable_to_non_nullable
as Set<String>,reminderOffsets: freezed == reminderOffsets ? _self.reminderOffsets : reminderOffsets // ignore: cast_nullable_to_non_nullable
as List<int>?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,localUpdatedAt: null == localUpdatedAt ? _self.localUpdatedAt : localUpdatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,serverUpdatedAt: freezed == serverUpdatedAt ? _self.serverUpdatedAt : serverUpdatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}
/// Create a copy of Subscription
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BillingCycleCopyWith<$Res> get cycle {
  
  return $BillingCycleCopyWith<$Res>(_self.cycle, (value) {
    return _then(_self.copyWith(cycle: value));
  });
}
}


/// Adds pattern-matching-related methods to [Subscription].
extension SubscriptionPatterns on Subscription {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Subscription value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Subscription() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Subscription value)  $default,){
final _that = this;
switch (_that) {
case _Subscription():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Subscription value)?  $default,){
final _that = this;
switch (_that) {
case _Subscription() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String? userId,  String accountId,  String planName,  int? priceMinor,  String? currency,  BillingCycle cycle,  LocalDate anchorDate,  LocalDate nextDueDate,  bool autoRenew,  SubscriptionStatus status,  DataSource source,  bool isBundled,  String? bundledWith,  bool noExpiry,  QuotaUnit? quotaUnit,  int? quotaUsed,  int? quotaTotal,  String? quotaCurrency,  Set<String> manualFields,  List<int>? reminderOffsets,  String? note,  DateTime localUpdatedAt,  DateTime? serverUpdatedAt,  DateTime? deletedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Subscription() when $default != null:
return $default(_that.id,_that.userId,_that.accountId,_that.planName,_that.priceMinor,_that.currency,_that.cycle,_that.anchorDate,_that.nextDueDate,_that.autoRenew,_that.status,_that.source,_that.isBundled,_that.bundledWith,_that.noExpiry,_that.quotaUnit,_that.quotaUsed,_that.quotaTotal,_that.quotaCurrency,_that.manualFields,_that.reminderOffsets,_that.note,_that.localUpdatedAt,_that.serverUpdatedAt,_that.deletedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String? userId,  String accountId,  String planName,  int? priceMinor,  String? currency,  BillingCycle cycle,  LocalDate anchorDate,  LocalDate nextDueDate,  bool autoRenew,  SubscriptionStatus status,  DataSource source,  bool isBundled,  String? bundledWith,  bool noExpiry,  QuotaUnit? quotaUnit,  int? quotaUsed,  int? quotaTotal,  String? quotaCurrency,  Set<String> manualFields,  List<int>? reminderOffsets,  String? note,  DateTime localUpdatedAt,  DateTime? serverUpdatedAt,  DateTime? deletedAt)  $default,) {final _that = this;
switch (_that) {
case _Subscription():
return $default(_that.id,_that.userId,_that.accountId,_that.planName,_that.priceMinor,_that.currency,_that.cycle,_that.anchorDate,_that.nextDueDate,_that.autoRenew,_that.status,_that.source,_that.isBundled,_that.bundledWith,_that.noExpiry,_that.quotaUnit,_that.quotaUsed,_that.quotaTotal,_that.quotaCurrency,_that.manualFields,_that.reminderOffsets,_that.note,_that.localUpdatedAt,_that.serverUpdatedAt,_that.deletedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String? userId,  String accountId,  String planName,  int? priceMinor,  String? currency,  BillingCycle cycle,  LocalDate anchorDate,  LocalDate nextDueDate,  bool autoRenew,  SubscriptionStatus status,  DataSource source,  bool isBundled,  String? bundledWith,  bool noExpiry,  QuotaUnit? quotaUnit,  int? quotaUsed,  int? quotaTotal,  String? quotaCurrency,  Set<String> manualFields,  List<int>? reminderOffsets,  String? note,  DateTime localUpdatedAt,  DateTime? serverUpdatedAt,  DateTime? deletedAt)?  $default,) {final _that = this;
switch (_that) {
case _Subscription() when $default != null:
return $default(_that.id,_that.userId,_that.accountId,_that.planName,_that.priceMinor,_that.currency,_that.cycle,_that.anchorDate,_that.nextDueDate,_that.autoRenew,_that.status,_that.source,_that.isBundled,_that.bundledWith,_that.noExpiry,_that.quotaUnit,_that.quotaUsed,_that.quotaTotal,_that.quotaCurrency,_that.manualFields,_that.reminderOffsets,_that.note,_that.localUpdatedAt,_that.serverUpdatedAt,_that.deletedAt);case _:
  return null;

}
}

}

/// @nodoc


class _Subscription extends Subscription {
  const _Subscription({required this.id, this.userId, required this.accountId, required this.planName, this.priceMinor, this.currency, required this.cycle, required this.anchorDate, required this.nextDueDate, this.autoRenew = true, this.status = SubscriptionStatus.active, this.source = DataSource.manual, this.isBundled = false, this.bundledWith, this.noExpiry = false, this.quotaUnit, this.quotaUsed, this.quotaTotal, this.quotaCurrency,  Set<String> manualFields = const <String>{},  List<int>? reminderOffsets, this.note, required this.localUpdatedAt, this.serverUpdatedAt, this.deletedAt}): assert((priceMinor == null) == (currency == null), 'priceMinor and currency must both be set or both be null'),assert(quotaUsed == null || quotaUsed >= 0, 'quotaUsed must be >= 0'),assert(quotaTotal == null || quotaTotal >= 0, 'quotaTotal must be >= 0'),assert(quotaUnit != null || (quotaUsed == null && quotaTotal == null), 'quotaUsed and quotaTotal require quotaUnit to be set'),assert((quotaUnit == QuotaUnit.balanceMinor) == (quotaCurrency != null), 'quotaCurrency must be set if and only if quotaUnit is balanceMinor'),assert(quotaCurrency == null || quotaCurrency.length == 3, 'quotaCurrency must be a 3-letter ISO 4217 code'),_manualFields = manualFields,_reminderOffsets = reminderOffsets,super._();
  

/// uuid v4.
@override final  String id;
/// null while signed out; backfilled with the current user on first
/// Supabase sign-in, before upload (§3.1).
@override final  String? userId;
@override final  String accountId;
/// Plan name, e.g. "Plus".
@override final  String planName;
/// Price in the currency's minor unit; null = unknown.
@override final  int? priceMinor;
/// ISO 4217; null exactly when [priceMinor] is null.
@override final  String? currency;
@override final  BillingCycle cycle;
/// Billing anchor (first charge date).
@override final  LocalDate anchorDate;
/// Next due date (calendar date only).
@override final  LocalDate nextDueDate;
@override@JsonKey() final  bool autoRenew;
@override@JsonKey() final  SubscriptionStatus status;
@override@JsonKey() final  DataSource source;
/// V2: true for perk/bundled memberships (e.g. 88VIP); excluded from
/// monthly spend totals while keeping due-date reminders (§3.2).
@override@JsonKey() final  bool isBundled;
/// V2: optional parent bundle name (max 100 chars, e.g. "88VIP").
@override final  String? bundledWith;
/// V2: true for plans with no fixed expiry date (e.g. VPN expire=0 or
/// DeepSeek prepaid balance); excluded from due rollover/expiry (§3.2).
@override@JsonKey() final  bool noExpiry;
/// V2: optional quota measurement unit (`bytes`, `balanceMinor`, `credits`).
@override final  QuotaUnit? quotaUnit;
/// V2: optional non-negative consumed quota in [quotaUnit].
@override final  int? quotaUsed;
/// V2: optional non-negative total/remaining quota capacity in [quotaUnit].
@override final  int? quotaTotal;
/// V2: 3-letter ISO 4217 currency; non-null iff [quotaUnit] == balanceMinor.
@override final  String? quotaCurrency;
/// Fields edited by the user (planName / priceMinor / nextDueDate …);
/// reader results never overwrite them silently.
 final  Set<String> _manualFields;
/// Fields edited by the user (planName / priceMinor / nextDueDate …);
/// reader results never overwrite them silently.
@override@JsonKey() Set<String> get manualFields {
  if (_manualFields is EqualUnmodifiableSetView) return _manualFields;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_manualFields);
}

/// null = use device-wide settings; e.g. `[3, 1, 0]` (0 = due day).
 final  List<int>? _reminderOffsets;
/// null = use device-wide settings; e.g. `[3, 1, 0]` (0 = due day).
@override List<int>? get reminderOffsets {
  final value = _reminderOffsets;
  if (value == null) return null;
  if (_reminderOffsets is EqualUnmodifiableListView) return _reminderOffsets;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override final  String? note;
/// Last local modification (set even when offline).
@override final  DateTime localUpdatedAt;
/// Server `updated_at`; null until first synced. Sync cursors and
/// conflict resolution use only this (§5).
@override final  DateTime? serverUpdatedAt;
/// Soft delete.
@override final  DateTime? deletedAt;

/// Create a copy of Subscription
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SubscriptionCopyWith<_Subscription> get copyWith => __$SubscriptionCopyWithImpl<_Subscription>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Subscription&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.planName, planName) || other.planName == planName)&&(identical(other.priceMinor, priceMinor) || other.priceMinor == priceMinor)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.cycle, cycle) || other.cycle == cycle)&&(identical(other.anchorDate, anchorDate) || other.anchorDate == anchorDate)&&(identical(other.nextDueDate, nextDueDate) || other.nextDueDate == nextDueDate)&&(identical(other.autoRenew, autoRenew) || other.autoRenew == autoRenew)&&(identical(other.status, status) || other.status == status)&&(identical(other.source, source) || other.source == source)&&(identical(other.isBundled, isBundled) || other.isBundled == isBundled)&&(identical(other.bundledWith, bundledWith) || other.bundledWith == bundledWith)&&(identical(other.noExpiry, noExpiry) || other.noExpiry == noExpiry)&&(identical(other.quotaUnit, quotaUnit) || other.quotaUnit == quotaUnit)&&(identical(other.quotaUsed, quotaUsed) || other.quotaUsed == quotaUsed)&&(identical(other.quotaTotal, quotaTotal) || other.quotaTotal == quotaTotal)&&(identical(other.quotaCurrency, quotaCurrency) || other.quotaCurrency == quotaCurrency)&&const DeepCollectionEquality().equals(other.manualFields, _manualFields)&&const DeepCollectionEquality().equals(other.reminderOffsets, _reminderOffsets)&&(identical(other.note, note) || other.note == note)&&(identical(other.localUpdatedAt, localUpdatedAt) || other.localUpdatedAt == localUpdatedAt)&&(identical(other.serverUpdatedAt, serverUpdatedAt) || other.serverUpdatedAt == serverUpdatedAt)&&(identical(other.deletedAt, deletedAt) || other.deletedAt == deletedAt));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,id,userId,accountId,planName,priceMinor,currency,cycle,anchorDate,nextDueDate,autoRenew,status,source,isBundled,bundledWith,noExpiry,quotaUnit,quotaUsed,quotaTotal,quotaCurrency,const DeepCollectionEquality().hash(_manualFields),const DeepCollectionEquality().hash(_reminderOffsets),note,localUpdatedAt,serverUpdatedAt,deletedAt]);
}

@override
String toString() {
    return 'Subscription(id: $id, userId: $userId, accountId: $accountId, planName: $planName, priceMinor: $priceMinor, currency: $currency, cycle: $cycle, anchorDate: $anchorDate, nextDueDate: $nextDueDate, autoRenew: $autoRenew, status: $status, source: $source, isBundled: $isBundled, bundledWith: $bundledWith, noExpiry: $noExpiry, quotaUnit: $quotaUnit, quotaUsed: $quotaUsed, quotaTotal: $quotaTotal, quotaCurrency: $quotaCurrency, manualFields: $manualFields, reminderOffsets: $reminderOffsets, note: $note, localUpdatedAt: $localUpdatedAt, serverUpdatedAt: $serverUpdatedAt, deletedAt: $deletedAt)';
}


}

/// @nodoc
abstract mixin class _$SubscriptionCopyWith<$Res> implements $SubscriptionCopyWith<$Res> {
  factory _$SubscriptionCopyWith(_Subscription value, $Res Function(_Subscription) _then) = __$SubscriptionCopyWithImpl;
@override @useResult
$Res call({
 String id, String? userId, String accountId, String planName, int? priceMinor, String? currency, BillingCycle cycle, LocalDate anchorDate, LocalDate nextDueDate, bool autoRenew, SubscriptionStatus status, DataSource source, bool isBundled, String? bundledWith, bool noExpiry, QuotaUnit? quotaUnit, int? quotaUsed, int? quotaTotal, String? quotaCurrency, Set<String> manualFields, List<int>? reminderOffsets, String? note, DateTime localUpdatedAt, DateTime? serverUpdatedAt, DateTime? deletedAt
});


@override $BillingCycleCopyWith<$Res> get cycle;

}
/// @nodoc
class __$SubscriptionCopyWithImpl<$Res>
    implements _$SubscriptionCopyWith<$Res> {
  __$SubscriptionCopyWithImpl(this._self, this._then);

  final _Subscription _self;
  final $Res Function(_Subscription) _then;

/// Create a copy of Subscription
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? userId = freezed,Object? accountId = null,Object? planName = null,Object? priceMinor = freezed,Object? currency = freezed,Object? cycle = null,Object? anchorDate = null,Object? nextDueDate = null,Object? autoRenew = null,Object? status = null,Object? source = null,Object? isBundled = null,Object? bundledWith = freezed,Object? noExpiry = null,Object? quotaUnit = freezed,Object? quotaUsed = freezed,Object? quotaTotal = freezed,Object? quotaCurrency = freezed,Object? manualFields = null,Object? reminderOffsets = freezed,Object? note = freezed,Object? localUpdatedAt = null,Object? serverUpdatedAt = freezed,Object? deletedAt = freezed,}) {
  return _then(_Subscription(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: freezed == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String?,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,planName: null == planName ? _self.planName : planName // ignore: cast_nullable_to_non_nullable
as String,priceMinor: freezed == priceMinor ? _self.priceMinor : priceMinor // ignore: cast_nullable_to_non_nullable
as int?,currency: freezed == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String?,cycle: null == cycle ? _self.cycle : cycle // ignore: cast_nullable_to_non_nullable
as BillingCycle,anchorDate: null == anchorDate ? _self.anchorDate : anchorDate // ignore: cast_nullable_to_non_nullable
as LocalDate,nextDueDate: null == nextDueDate ? _self.nextDueDate : nextDueDate // ignore: cast_nullable_to_non_nullable
as LocalDate,autoRenew: null == autoRenew ? _self.autoRenew : autoRenew // ignore: cast_nullable_to_non_nullable
as bool,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as SubscriptionStatus,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DataSource,isBundled: null == isBundled ? _self.isBundled : isBundled // ignore: cast_nullable_to_non_nullable
as bool,bundledWith: freezed == bundledWith ? _self.bundledWith : bundledWith // ignore: cast_nullable_to_non_nullable
as String?,noExpiry: null == noExpiry ? _self.noExpiry : noExpiry // ignore: cast_nullable_to_non_nullable
as bool,quotaUnit: freezed == quotaUnit ? _self.quotaUnit : quotaUnit // ignore: cast_nullable_to_non_nullable
as QuotaUnit?,quotaUsed: freezed == quotaUsed ? _self.quotaUsed : quotaUsed // ignore: cast_nullable_to_non_nullable
as int?,quotaTotal: freezed == quotaTotal ? _self.quotaTotal : quotaTotal // ignore: cast_nullable_to_non_nullable
as int?,quotaCurrency: freezed == quotaCurrency ? _self.quotaCurrency : quotaCurrency // ignore: cast_nullable_to_non_nullable
as String?,manualFields: null == manualFields ? _self._manualFields : manualFields // ignore: cast_nullable_to_non_nullable
as Set<String>,reminderOffsets: freezed == reminderOffsets ? _self._reminderOffsets : reminderOffsets // ignore: cast_nullable_to_non_nullable
as List<int>?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,localUpdatedAt: null == localUpdatedAt ? _self.localUpdatedAt : localUpdatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,serverUpdatedAt: freezed == serverUpdatedAt ? _self.serverUpdatedAt : serverUpdatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,deletedAt: freezed == deletedAt ? _self.deletedAt : deletedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

/// Create a copy of Subscription
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BillingCycleCopyWith<$Res> get cycle {
  
  return $BillingCycleCopyWith<$Res>(_self.cycle, (value) {
    return _then(_self.copyWith(cycle: value));
  });
}
}

// dart format on
