// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'subscription_snapshot.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SubscriptionSnapshot {

 String? get planName;/// Email or user name of the signed-in account, for its label.
 String? get accountName; LocalDate? get nextDueDate; bool? get autoRenew; int? get priceMinor; String? get currency;/// Billing period for a new subscription. Readers do not report it; the
/// confirm page fills it in. Ignored when a subscription exists already.
 BillingCycle? get cycle;/// Optional originating [DataSource] (`webReader`, `subUrl`, `apiKey`).
/// Defaults to [DataSource.webReader] when applied if null.
 DataSource? get source;/// V2: true for permanent traffic packs (`expire=0`) or prepaid balances.
 bool? get noExpiry;/// V2: quota 4-tuple extracted by VPN / V2Board / API balance readers.
 QuotaUnit? get quotaUnit; int? get quotaUsed; int? get quotaTotal; String? get quotaCurrency;
/// Create a copy of SubscriptionSnapshot
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SubscriptionSnapshotCopyWith<SubscriptionSnapshot> get copyWith => _$SubscriptionSnapshotCopyWithImpl<SubscriptionSnapshot>(this as SubscriptionSnapshot, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SubscriptionSnapshot;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SubscriptionSnapshot&&(identical(other.planName, _this.planName) || other.planName == _this.planName)&&(identical(other.accountName, _this.accountName) || other.accountName == _this.accountName)&&(identical(other.nextDueDate, _this.nextDueDate) || other.nextDueDate == _this.nextDueDate)&&(identical(other.autoRenew, _this.autoRenew) || other.autoRenew == _this.autoRenew)&&(identical(other.priceMinor, _this.priceMinor) || other.priceMinor == _this.priceMinor)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.cycle, _this.cycle) || other.cycle == _this.cycle)&&(identical(other.source, _this.source) || other.source == _this.source)&&(identical(other.noExpiry, _this.noExpiry) || other.noExpiry == _this.noExpiry)&&(identical(other.quotaUnit, _this.quotaUnit) || other.quotaUnit == _this.quotaUnit)&&(identical(other.quotaUsed, _this.quotaUsed) || other.quotaUsed == _this.quotaUsed)&&(identical(other.quotaTotal, _this.quotaTotal) || other.quotaTotal == _this.quotaTotal)&&(identical(other.quotaCurrency, _this.quotaCurrency) || other.quotaCurrency == _this.quotaCurrency));
}


@override
int get hashCode {
  final _this = this as SubscriptionSnapshot;
  return Object.hash(runtimeType,_this.planName,_this.accountName,_this.nextDueDate,_this.autoRenew,_this.priceMinor,_this.currency,_this.cycle,_this.source,_this.noExpiry,_this.quotaUnit,_this.quotaUsed,_this.quotaTotal,_this.quotaCurrency);
}

@override
String toString() {
  final _this = this as SubscriptionSnapshot;
  return 'SubscriptionSnapshot(planName: ${_this.planName}, accountName: ${_this.accountName}, nextDueDate: ${_this.nextDueDate}, autoRenew: ${_this.autoRenew}, priceMinor: ${_this.priceMinor}, currency: ${_this.currency}, cycle: ${_this.cycle}, source: ${_this.source}, noExpiry: ${_this.noExpiry}, quotaUnit: ${_this.quotaUnit}, quotaUsed: ${_this.quotaUsed}, quotaTotal: ${_this.quotaTotal}, quotaCurrency: ${_this.quotaCurrency})';
}


}

/// @nodoc
abstract mixin class $SubscriptionSnapshotCopyWith<$Res>  {
  factory $SubscriptionSnapshotCopyWith(SubscriptionSnapshot value, $Res Function(SubscriptionSnapshot) _then) = _$SubscriptionSnapshotCopyWithImpl;
@useResult
$Res call({
 String? planName, String? accountName, LocalDate? nextDueDate, bool? autoRenew, int? priceMinor, String? currency, BillingCycle? cycle, DataSource? source, bool? noExpiry, QuotaUnit? quotaUnit, int? quotaUsed, int? quotaTotal, String? quotaCurrency
});


$BillingCycleCopyWith<$Res>? get cycle;

}
/// @nodoc
class _$SubscriptionSnapshotCopyWithImpl<$Res>
    implements $SubscriptionSnapshotCopyWith<$Res> {
  _$SubscriptionSnapshotCopyWithImpl(this._self, this._then);

  final SubscriptionSnapshot _self;
  final $Res Function(SubscriptionSnapshot) _then;

/// Create a copy of SubscriptionSnapshot
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? planName = freezed,Object? accountName = freezed,Object? nextDueDate = freezed,Object? autoRenew = freezed,Object? priceMinor = freezed,Object? currency = freezed,Object? cycle = freezed,Object? source = freezed,Object? noExpiry = freezed,Object? quotaUnit = freezed,Object? quotaUsed = freezed,Object? quotaTotal = freezed,Object? quotaCurrency = freezed,}) {
  return _then(SubscriptionSnapshot(
planName: freezed == planName ? _self.planName : planName // ignore: cast_nullable_to_non_nullable
as String?,accountName: freezed == accountName ? _self.accountName : accountName // ignore: cast_nullable_to_non_nullable
as String?,nextDueDate: freezed == nextDueDate ? _self.nextDueDate : nextDueDate // ignore: cast_nullable_to_non_nullable
as LocalDate?,autoRenew: freezed == autoRenew ? _self.autoRenew : autoRenew // ignore: cast_nullable_to_non_nullable
as bool?,priceMinor: freezed == priceMinor ? _self.priceMinor : priceMinor // ignore: cast_nullable_to_non_nullable
as int?,currency: freezed == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String?,cycle: freezed == cycle ? _self.cycle : cycle // ignore: cast_nullable_to_non_nullable
as BillingCycle?,source: freezed == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DataSource?,noExpiry: freezed == noExpiry ? _self.noExpiry : noExpiry // ignore: cast_nullable_to_non_nullable
as bool?,quotaUnit: freezed == quotaUnit ? _self.quotaUnit : quotaUnit // ignore: cast_nullable_to_non_nullable
as QuotaUnit?,quotaUsed: freezed == quotaUsed ? _self.quotaUsed : quotaUsed // ignore: cast_nullable_to_non_nullable
as int?,quotaTotal: freezed == quotaTotal ? _self.quotaTotal : quotaTotal // ignore: cast_nullable_to_non_nullable
as int?,quotaCurrency: freezed == quotaCurrency ? _self.quotaCurrency : quotaCurrency // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of SubscriptionSnapshot
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BillingCycleCopyWith<$Res>? get cycle {
    if (_self.cycle == null) {
    return null;
  }

  return $BillingCycleCopyWith<$Res>(_self.cycle!, (value) {
    return _then(_self.copyWith(cycle: value));
  });
}
}


/// Adds pattern-matching-related methods to [SubscriptionSnapshot].
extension SubscriptionSnapshotPatterns on SubscriptionSnapshot {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SubscriptionSnapshot value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SubscriptionSnapshot() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SubscriptionSnapshot value)  $default,){
final _that = this;
switch (_that) {
case _SubscriptionSnapshot():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SubscriptionSnapshot value)?  $default,){
final _that = this;
switch (_that) {
case _SubscriptionSnapshot() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? planName,  String? accountName,  LocalDate? nextDueDate,  bool? autoRenew,  int? priceMinor,  String? currency,  BillingCycle? cycle,  DataSource? source,  bool? noExpiry,  QuotaUnit? quotaUnit,  int? quotaUsed,  int? quotaTotal,  String? quotaCurrency)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SubscriptionSnapshot() when $default != null:
return $default(_that.planName,_that.accountName,_that.nextDueDate,_that.autoRenew,_that.priceMinor,_that.currency,_that.cycle,_that.source,_that.noExpiry,_that.quotaUnit,_that.quotaUsed,_that.quotaTotal,_that.quotaCurrency);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? planName,  String? accountName,  LocalDate? nextDueDate,  bool? autoRenew,  int? priceMinor,  String? currency,  BillingCycle? cycle,  DataSource? source,  bool? noExpiry,  QuotaUnit? quotaUnit,  int? quotaUsed,  int? quotaTotal,  String? quotaCurrency)  $default,) {final _that = this;
switch (_that) {
case _SubscriptionSnapshot():
return $default(_that.planName,_that.accountName,_that.nextDueDate,_that.autoRenew,_that.priceMinor,_that.currency,_that.cycle,_that.source,_that.noExpiry,_that.quotaUnit,_that.quotaUsed,_that.quotaTotal,_that.quotaCurrency);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? planName,  String? accountName,  LocalDate? nextDueDate,  bool? autoRenew,  int? priceMinor,  String? currency,  BillingCycle? cycle,  DataSource? source,  bool? noExpiry,  QuotaUnit? quotaUnit,  int? quotaUsed,  int? quotaTotal,  String? quotaCurrency)?  $default,) {final _that = this;
switch (_that) {
case _SubscriptionSnapshot() when $default != null:
return $default(_that.planName,_that.accountName,_that.nextDueDate,_that.autoRenew,_that.priceMinor,_that.currency,_that.cycle,_that.source,_that.noExpiry,_that.quotaUnit,_that.quotaUsed,_that.quotaTotal,_that.quotaCurrency);case _:
  return null;

}
}

}

/// @nodoc


class _SubscriptionSnapshot implements SubscriptionSnapshot {
  const _SubscriptionSnapshot({this.planName, this.accountName, this.nextDueDate, this.autoRenew, this.priceMinor, this.currency, this.cycle, this.source, this.noExpiry, this.quotaUnit, this.quotaUsed, this.quotaTotal, this.quotaCurrency});
  

@override final  String? planName;
/// Email or user name of the signed-in account, for its label.
@override final  String? accountName;
@override final  LocalDate? nextDueDate;
@override final  bool? autoRenew;
@override final  int? priceMinor;
@override final  String? currency;
/// Billing period for a new subscription. Readers do not report it; the
/// confirm page fills it in. Ignored when a subscription exists already.
@override final  BillingCycle? cycle;
/// Optional originating [DataSource] (`webReader`, `subUrl`, `apiKey`).
/// Defaults to [DataSource.webReader] when applied if null.
@override final  DataSource? source;
/// V2: true for permanent traffic packs (`expire=0`) or prepaid balances.
@override final  bool? noExpiry;
/// V2: quota 4-tuple extracted by VPN / V2Board / API balance readers.
@override final  QuotaUnit? quotaUnit;
@override final  int? quotaUsed;
@override final  int? quotaTotal;
@override final  String? quotaCurrency;

/// Create a copy of SubscriptionSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SubscriptionSnapshotCopyWith<_SubscriptionSnapshot> get copyWith => __$SubscriptionSnapshotCopyWithImpl<_SubscriptionSnapshot>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SubscriptionSnapshot&&(identical(other.planName, planName) || other.planName == planName)&&(identical(other.accountName, accountName) || other.accountName == accountName)&&(identical(other.nextDueDate, nextDueDate) || other.nextDueDate == nextDueDate)&&(identical(other.autoRenew, autoRenew) || other.autoRenew == autoRenew)&&(identical(other.priceMinor, priceMinor) || other.priceMinor == priceMinor)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.cycle, cycle) || other.cycle == cycle)&&(identical(other.source, source) || other.source == source)&&(identical(other.noExpiry, noExpiry) || other.noExpiry == noExpiry)&&(identical(other.quotaUnit, quotaUnit) || other.quotaUnit == quotaUnit)&&(identical(other.quotaUsed, quotaUsed) || other.quotaUsed == quotaUsed)&&(identical(other.quotaTotal, quotaTotal) || other.quotaTotal == quotaTotal)&&(identical(other.quotaCurrency, quotaCurrency) || other.quotaCurrency == quotaCurrency));
}


@override
int get hashCode {
    return Object.hash(runtimeType,planName,accountName,nextDueDate,autoRenew,priceMinor,currency,cycle,source,noExpiry,quotaUnit,quotaUsed,quotaTotal,quotaCurrency);
}

@override
String toString() {
    return 'SubscriptionSnapshot(planName: $planName, accountName: $accountName, nextDueDate: $nextDueDate, autoRenew: $autoRenew, priceMinor: $priceMinor, currency: $currency, cycle: $cycle, source: $source, noExpiry: $noExpiry, quotaUnit: $quotaUnit, quotaUsed: $quotaUsed, quotaTotal: $quotaTotal, quotaCurrency: $quotaCurrency)';
}


}

/// @nodoc
abstract mixin class _$SubscriptionSnapshotCopyWith<$Res> implements $SubscriptionSnapshotCopyWith<$Res> {
  factory _$SubscriptionSnapshotCopyWith(_SubscriptionSnapshot value, $Res Function(_SubscriptionSnapshot) _then) = __$SubscriptionSnapshotCopyWithImpl;
@override @useResult
$Res call({
 String? planName, String? accountName, LocalDate? nextDueDate, bool? autoRenew, int? priceMinor, String? currency, BillingCycle? cycle, DataSource? source, bool? noExpiry, QuotaUnit? quotaUnit, int? quotaUsed, int? quotaTotal, String? quotaCurrency
});


@override $BillingCycleCopyWith<$Res>? get cycle;

}
/// @nodoc
class __$SubscriptionSnapshotCopyWithImpl<$Res>
    implements _$SubscriptionSnapshotCopyWith<$Res> {
  __$SubscriptionSnapshotCopyWithImpl(this._self, this._then);

  final _SubscriptionSnapshot _self;
  final $Res Function(_SubscriptionSnapshot) _then;

/// Create a copy of SubscriptionSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? planName = freezed,Object? accountName = freezed,Object? nextDueDate = freezed,Object? autoRenew = freezed,Object? priceMinor = freezed,Object? currency = freezed,Object? cycle = freezed,Object? source = freezed,Object? noExpiry = freezed,Object? quotaUnit = freezed,Object? quotaUsed = freezed,Object? quotaTotal = freezed,Object? quotaCurrency = freezed,}) {
  return _then(_SubscriptionSnapshot(
planName: freezed == planName ? _self.planName : planName // ignore: cast_nullable_to_non_nullable
as String?,accountName: freezed == accountName ? _self.accountName : accountName // ignore: cast_nullable_to_non_nullable
as String?,nextDueDate: freezed == nextDueDate ? _self.nextDueDate : nextDueDate // ignore: cast_nullable_to_non_nullable
as LocalDate?,autoRenew: freezed == autoRenew ? _self.autoRenew : autoRenew // ignore: cast_nullable_to_non_nullable
as bool?,priceMinor: freezed == priceMinor ? _self.priceMinor : priceMinor // ignore: cast_nullable_to_non_nullable
as int?,currency: freezed == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String?,cycle: freezed == cycle ? _self.cycle : cycle // ignore: cast_nullable_to_non_nullable
as BillingCycle?,source: freezed == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as DataSource?,noExpiry: freezed == noExpiry ? _self.noExpiry : noExpiry // ignore: cast_nullable_to_non_nullable
as bool?,quotaUnit: freezed == quotaUnit ? _self.quotaUnit : quotaUnit // ignore: cast_nullable_to_non_nullable
as QuotaUnit?,quotaUsed: freezed == quotaUsed ? _self.quotaUsed : quotaUsed // ignore: cast_nullable_to_non_nullable
as int?,quotaTotal: freezed == quotaTotal ? _self.quotaTotal : quotaTotal // ignore: cast_nullable_to_non_nullable
as int?,quotaCurrency: freezed == quotaCurrency ? _self.quotaCurrency : quotaCurrency // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of SubscriptionSnapshot
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BillingCycleCopyWith<$Res>? get cycle {
    if (_self.cycle == null) {
    return null;
  }

  return $BillingCycleCopyWith<$Res>(_self.cycle!, (value) {
    return _then(_self.copyWith(cycle: value));
  });
}
}

// dart format on
