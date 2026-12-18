// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'subscription_draft.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SubscriptionDraft {

 String? get id; String get accountId; String get planName; int get priceMinor; String get currency; BillingCycle get cycle; LocalDate get anchorDate; LocalDate? get nextDueDate; bool get autoRenew; SubscriptionStatus get status; bool get isBundled; String? get bundledWith; bool get noExpiry; QuotaUnit? get quotaUnit; int? get quotaUsed; int? get quotaTotal; String? get quotaCurrency; List<int>? get reminderOffsets; String? get note; Set<String> get editedFields;
/// Create a copy of SubscriptionDraft
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SubscriptionDraftCopyWith<SubscriptionDraft> get copyWith => _$SubscriptionDraftCopyWithImpl<SubscriptionDraft>(this as SubscriptionDraft, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SubscriptionDraft;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SubscriptionDraft&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.planName, _this.planName) || other.planName == _this.planName)&&(identical(other.priceMinor, _this.priceMinor) || other.priceMinor == _this.priceMinor)&&(identical(other.currency, _this.currency) || other.currency == _this.currency)&&(identical(other.cycle, _this.cycle) || other.cycle == _this.cycle)&&(identical(other.anchorDate, _this.anchorDate) || other.anchorDate == _this.anchorDate)&&(identical(other.nextDueDate, _this.nextDueDate) || other.nextDueDate == _this.nextDueDate)&&(identical(other.autoRenew, _this.autoRenew) || other.autoRenew == _this.autoRenew)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.isBundled, _this.isBundled) || other.isBundled == _this.isBundled)&&(identical(other.bundledWith, _this.bundledWith) || other.bundledWith == _this.bundledWith)&&(identical(other.noExpiry, _this.noExpiry) || other.noExpiry == _this.noExpiry)&&(identical(other.quotaUnit, _this.quotaUnit) || other.quotaUnit == _this.quotaUnit)&&(identical(other.quotaUsed, _this.quotaUsed) || other.quotaUsed == _this.quotaUsed)&&(identical(other.quotaTotal, _this.quotaTotal) || other.quotaTotal == _this.quotaTotal)&&(identical(other.quotaCurrency, _this.quotaCurrency) || other.quotaCurrency == _this.quotaCurrency)&&const DeepCollectionEquality().equals(other.reminderOffsets, _this.reminderOffsets)&&(identical(other.note, _this.note) || other.note == _this.note)&&const DeepCollectionEquality().equals(other.editedFields, _this.editedFields));
}


@override
int get hashCode {
  final _this = this as SubscriptionDraft;
  return Object.hashAll([runtimeType,_this.id,_this.accountId,_this.planName,_this.priceMinor,_this.currency,_this.cycle,_this.anchorDate,_this.nextDueDate,_this.autoRenew,_this.status,_this.isBundled,_this.bundledWith,_this.noExpiry,_this.quotaUnit,_this.quotaUsed,_this.quotaTotal,_this.quotaCurrency,const DeepCollectionEquality().hash(_this.reminderOffsets),_this.note,const DeepCollectionEquality().hash(_this.editedFields)]);
}

@override
String toString() {
  final _this = this as SubscriptionDraft;
  return 'SubscriptionDraft(id: ${_this.id}, accountId: ${_this.accountId}, planName: ${_this.planName}, priceMinor: ${_this.priceMinor}, currency: ${_this.currency}, cycle: ${_this.cycle}, anchorDate: ${_this.anchorDate}, nextDueDate: ${_this.nextDueDate}, autoRenew: ${_this.autoRenew}, status: ${_this.status}, isBundled: ${_this.isBundled}, bundledWith: ${_this.bundledWith}, noExpiry: ${_this.noExpiry}, quotaUnit: ${_this.quotaUnit}, quotaUsed: ${_this.quotaUsed}, quotaTotal: ${_this.quotaTotal}, quotaCurrency: ${_this.quotaCurrency}, reminderOffsets: ${_this.reminderOffsets}, note: ${_this.note}, editedFields: ${_this.editedFields})';
}


}

/// @nodoc
abstract mixin class $SubscriptionDraftCopyWith<$Res>  {
  factory $SubscriptionDraftCopyWith(SubscriptionDraft value, $Res Function(SubscriptionDraft) _then) = _$SubscriptionDraftCopyWithImpl;
@useResult
$Res call({
 String? id, String accountId, String planName, int priceMinor, String currency, BillingCycle cycle, LocalDate anchorDate, LocalDate? nextDueDate, bool autoRenew, SubscriptionStatus status, bool isBundled, String? bundledWith, bool noExpiry, QuotaUnit? quotaUnit, int? quotaUsed, int? quotaTotal, String? quotaCurrency, List<int>? reminderOffsets, String? note, Set<String> editedFields
});


$BillingCycleCopyWith<$Res> get cycle;

}
/// @nodoc
class _$SubscriptionDraftCopyWithImpl<$Res>
    implements $SubscriptionDraftCopyWith<$Res> {
  _$SubscriptionDraftCopyWithImpl(this._self, this._then);

  final SubscriptionDraft _self;
  final $Res Function(SubscriptionDraft) _then;

/// Create a copy of SubscriptionDraft
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? accountId = null,Object? planName = null,Object? priceMinor = null,Object? currency = null,Object? cycle = null,Object? anchorDate = null,Object? nextDueDate = freezed,Object? autoRenew = null,Object? status = null,Object? isBundled = null,Object? bundledWith = freezed,Object? noExpiry = null,Object? quotaUnit = freezed,Object? quotaUsed = freezed,Object? quotaTotal = freezed,Object? quotaCurrency = freezed,Object? reminderOffsets = freezed,Object? note = freezed,Object? editedFields = null,}) {
  return _then(SubscriptionDraft(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,planName: null == planName ? _self.planName : planName // ignore: cast_nullable_to_non_nullable
as String,priceMinor: null == priceMinor ? _self.priceMinor : priceMinor // ignore: cast_nullable_to_non_nullable
as int,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,cycle: null == cycle ? _self.cycle : cycle // ignore: cast_nullable_to_non_nullable
as BillingCycle,anchorDate: null == anchorDate ? _self.anchorDate : anchorDate // ignore: cast_nullable_to_non_nullable
as LocalDate,nextDueDate: freezed == nextDueDate ? _self.nextDueDate : nextDueDate // ignore: cast_nullable_to_non_nullable
as LocalDate?,autoRenew: null == autoRenew ? _self.autoRenew : autoRenew // ignore: cast_nullable_to_non_nullable
as bool,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as SubscriptionStatus,isBundled: null == isBundled ? _self.isBundled : isBundled // ignore: cast_nullable_to_non_nullable
as bool,bundledWith: freezed == bundledWith ? _self.bundledWith : bundledWith // ignore: cast_nullable_to_non_nullable
as String?,noExpiry: null == noExpiry ? _self.noExpiry : noExpiry // ignore: cast_nullable_to_non_nullable
as bool,quotaUnit: freezed == quotaUnit ? _self.quotaUnit : quotaUnit // ignore: cast_nullable_to_non_nullable
as QuotaUnit?,quotaUsed: freezed == quotaUsed ? _self.quotaUsed : quotaUsed // ignore: cast_nullable_to_non_nullable
as int?,quotaTotal: freezed == quotaTotal ? _self.quotaTotal : quotaTotal // ignore: cast_nullable_to_non_nullable
as int?,quotaCurrency: freezed == quotaCurrency ? _self.quotaCurrency : quotaCurrency // ignore: cast_nullable_to_non_nullable
as String?,reminderOffsets: freezed == reminderOffsets ? _self.reminderOffsets : reminderOffsets // ignore: cast_nullable_to_non_nullable
as List<int>?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,editedFields: null == editedFields ? _self.editedFields : editedFields // ignore: cast_nullable_to_non_nullable
as Set<String>,
  ));
}
/// Create a copy of SubscriptionDraft
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BillingCycleCopyWith<$Res> get cycle {
  
  return $BillingCycleCopyWith<$Res>(_self.cycle, (value) {
    return _then(_self.copyWith(cycle: value));
  });
}
}


/// Adds pattern-matching-related methods to [SubscriptionDraft].
extension SubscriptionDraftPatterns on SubscriptionDraft {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SubscriptionDraft value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SubscriptionDraft() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SubscriptionDraft value)  $default,){
final _that = this;
switch (_that) {
case _SubscriptionDraft():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SubscriptionDraft value)?  $default,){
final _that = this;
switch (_that) {
case _SubscriptionDraft() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? id,  String accountId,  String planName,  int priceMinor,  String currency,  BillingCycle cycle,  LocalDate anchorDate,  LocalDate? nextDueDate,  bool autoRenew,  SubscriptionStatus status,  bool isBundled,  String? bundledWith,  bool noExpiry,  QuotaUnit? quotaUnit,  int? quotaUsed,  int? quotaTotal,  String? quotaCurrency,  List<int>? reminderOffsets,  String? note,  Set<String> editedFields)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SubscriptionDraft() when $default != null:
return $default(_that.id,_that.accountId,_that.planName,_that.priceMinor,_that.currency,_that.cycle,_that.anchorDate,_that.nextDueDate,_that.autoRenew,_that.status,_that.isBundled,_that.bundledWith,_that.noExpiry,_that.quotaUnit,_that.quotaUsed,_that.quotaTotal,_that.quotaCurrency,_that.reminderOffsets,_that.note,_that.editedFields);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? id,  String accountId,  String planName,  int priceMinor,  String currency,  BillingCycle cycle,  LocalDate anchorDate,  LocalDate? nextDueDate,  bool autoRenew,  SubscriptionStatus status,  bool isBundled,  String? bundledWith,  bool noExpiry,  QuotaUnit? quotaUnit,  int? quotaUsed,  int? quotaTotal,  String? quotaCurrency,  List<int>? reminderOffsets,  String? note,  Set<String> editedFields)  $default,) {final _that = this;
switch (_that) {
case _SubscriptionDraft():
return $default(_that.id,_that.accountId,_that.planName,_that.priceMinor,_that.currency,_that.cycle,_that.anchorDate,_that.nextDueDate,_that.autoRenew,_that.status,_that.isBundled,_that.bundledWith,_that.noExpiry,_that.quotaUnit,_that.quotaUsed,_that.quotaTotal,_that.quotaCurrency,_that.reminderOffsets,_that.note,_that.editedFields);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? id,  String accountId,  String planName,  int priceMinor,  String currency,  BillingCycle cycle,  LocalDate anchorDate,  LocalDate? nextDueDate,  bool autoRenew,  SubscriptionStatus status,  bool isBundled,  String? bundledWith,  bool noExpiry,  QuotaUnit? quotaUnit,  int? quotaUsed,  int? quotaTotal,  String? quotaCurrency,  List<int>? reminderOffsets,  String? note,  Set<String> editedFields)?  $default,) {final _that = this;
switch (_that) {
case _SubscriptionDraft() when $default != null:
return $default(_that.id,_that.accountId,_that.planName,_that.priceMinor,_that.currency,_that.cycle,_that.anchorDate,_that.nextDueDate,_that.autoRenew,_that.status,_that.isBundled,_that.bundledWith,_that.noExpiry,_that.quotaUnit,_that.quotaUsed,_that.quotaTotal,_that.quotaCurrency,_that.reminderOffsets,_that.note,_that.editedFields);case _:
  return null;

}
}

}

/// @nodoc


class _SubscriptionDraft implements SubscriptionDraft {
  const _SubscriptionDraft({this.id, required this.accountId, this.planName = '', required this.priceMinor, required this.currency, required this.cycle, required this.anchorDate, this.nextDueDate, this.autoRenew = true, this.status = SubscriptionStatus.active, this.isBundled = false, this.bundledWith, this.noExpiry = false, this.quotaUnit, this.quotaUsed, this.quotaTotal, this.quotaCurrency,  List<int>? reminderOffsets, this.note,  Set<String> editedFields = const <String>{}}): _reminderOffsets = reminderOffsets,_editedFields = editedFields;
  

@override final  String? id;
@override final  String accountId;
@override@JsonKey() final  String planName;
@override final  int priceMinor;
@override final  String currency;
@override final  BillingCycle cycle;
@override final  LocalDate anchorDate;
@override final  LocalDate? nextDueDate;
@override@JsonKey() final  bool autoRenew;
@override@JsonKey() final  SubscriptionStatus status;
@override@JsonKey() final  bool isBundled;
@override final  String? bundledWith;
@override@JsonKey() final  bool noExpiry;
@override final  QuotaUnit? quotaUnit;
@override final  int? quotaUsed;
@override final  int? quotaTotal;
@override final  String? quotaCurrency;
 final  List<int>? _reminderOffsets;
@override List<int>? get reminderOffsets {
  final value = _reminderOffsets;
  if (value == null) return null;
  if (_reminderOffsets is EqualUnmodifiableListView) return _reminderOffsets;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override final  String? note;
 final  Set<String> _editedFields;
@override@JsonKey() Set<String> get editedFields {
  if (_editedFields is EqualUnmodifiableSetView) return _editedFields;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_editedFields);
}


/// Create a copy of SubscriptionDraft
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SubscriptionDraftCopyWith<_SubscriptionDraft> get copyWith => __$SubscriptionDraftCopyWithImpl<_SubscriptionDraft>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SubscriptionDraft&&(identical(other.id, id) || other.id == id)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.planName, planName) || other.planName == planName)&&(identical(other.priceMinor, priceMinor) || other.priceMinor == priceMinor)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.cycle, cycle) || other.cycle == cycle)&&(identical(other.anchorDate, anchorDate) || other.anchorDate == anchorDate)&&(identical(other.nextDueDate, nextDueDate) || other.nextDueDate == nextDueDate)&&(identical(other.autoRenew, autoRenew) || other.autoRenew == autoRenew)&&(identical(other.status, status) || other.status == status)&&(identical(other.isBundled, isBundled) || other.isBundled == isBundled)&&(identical(other.bundledWith, bundledWith) || other.bundledWith == bundledWith)&&(identical(other.noExpiry, noExpiry) || other.noExpiry == noExpiry)&&(identical(other.quotaUnit, quotaUnit) || other.quotaUnit == quotaUnit)&&(identical(other.quotaUsed, quotaUsed) || other.quotaUsed == quotaUsed)&&(identical(other.quotaTotal, quotaTotal) || other.quotaTotal == quotaTotal)&&(identical(other.quotaCurrency, quotaCurrency) || other.quotaCurrency == quotaCurrency)&&const DeepCollectionEquality().equals(other.reminderOffsets, _reminderOffsets)&&(identical(other.note, note) || other.note == note)&&const DeepCollectionEquality().equals(other.editedFields, _editedFields));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,id,accountId,planName,priceMinor,currency,cycle,anchorDate,nextDueDate,autoRenew,status,isBundled,bundledWith,noExpiry,quotaUnit,quotaUsed,quotaTotal,quotaCurrency,const DeepCollectionEquality().hash(_reminderOffsets),note,const DeepCollectionEquality().hash(_editedFields)]);
}

@override
String toString() {
    return 'SubscriptionDraft(id: $id, accountId: $accountId, planName: $planName, priceMinor: $priceMinor, currency: $currency, cycle: $cycle, anchorDate: $anchorDate, nextDueDate: $nextDueDate, autoRenew: $autoRenew, status: $status, isBundled: $isBundled, bundledWith: $bundledWith, noExpiry: $noExpiry, quotaUnit: $quotaUnit, quotaUsed: $quotaUsed, quotaTotal: $quotaTotal, quotaCurrency: $quotaCurrency, reminderOffsets: $reminderOffsets, note: $note, editedFields: $editedFields)';
}


}

/// @nodoc
abstract mixin class _$SubscriptionDraftCopyWith<$Res> implements $SubscriptionDraftCopyWith<$Res> {
  factory _$SubscriptionDraftCopyWith(_SubscriptionDraft value, $Res Function(_SubscriptionDraft) _then) = __$SubscriptionDraftCopyWithImpl;
@override @useResult
$Res call({
 String? id, String accountId, String planName, int priceMinor, String currency, BillingCycle cycle, LocalDate anchorDate, LocalDate? nextDueDate, bool autoRenew, SubscriptionStatus status, bool isBundled, String? bundledWith, bool noExpiry, QuotaUnit? quotaUnit, int? quotaUsed, int? quotaTotal, String? quotaCurrency, List<int>? reminderOffsets, String? note, Set<String> editedFields
});


@override $BillingCycleCopyWith<$Res> get cycle;

}
/// @nodoc
class __$SubscriptionDraftCopyWithImpl<$Res>
    implements _$SubscriptionDraftCopyWith<$Res> {
  __$SubscriptionDraftCopyWithImpl(this._self, this._then);

  final _SubscriptionDraft _self;
  final $Res Function(_SubscriptionDraft) _then;

/// Create a copy of SubscriptionDraft
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? accountId = null,Object? planName = null,Object? priceMinor = null,Object? currency = null,Object? cycle = null,Object? anchorDate = null,Object? nextDueDate = freezed,Object? autoRenew = null,Object? status = null,Object? isBundled = null,Object? bundledWith = freezed,Object? noExpiry = null,Object? quotaUnit = freezed,Object? quotaUsed = freezed,Object? quotaTotal = freezed,Object? quotaCurrency = freezed,Object? reminderOffsets = freezed,Object? note = freezed,Object? editedFields = null,}) {
  return _then(_SubscriptionDraft(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String?,accountId: null == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String,planName: null == planName ? _self.planName : planName // ignore: cast_nullable_to_non_nullable
as String,priceMinor: null == priceMinor ? _self.priceMinor : priceMinor // ignore: cast_nullable_to_non_nullable
as int,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,cycle: null == cycle ? _self.cycle : cycle // ignore: cast_nullable_to_non_nullable
as BillingCycle,anchorDate: null == anchorDate ? _self.anchorDate : anchorDate // ignore: cast_nullable_to_non_nullable
as LocalDate,nextDueDate: freezed == nextDueDate ? _self.nextDueDate : nextDueDate // ignore: cast_nullable_to_non_nullable
as LocalDate?,autoRenew: null == autoRenew ? _self.autoRenew : autoRenew // ignore: cast_nullable_to_non_nullable
as bool,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as SubscriptionStatus,isBundled: null == isBundled ? _self.isBundled : isBundled // ignore: cast_nullable_to_non_nullable
as bool,bundledWith: freezed == bundledWith ? _self.bundledWith : bundledWith // ignore: cast_nullable_to_non_nullable
as String?,noExpiry: null == noExpiry ? _self.noExpiry : noExpiry // ignore: cast_nullable_to_non_nullable
as bool,quotaUnit: freezed == quotaUnit ? _self.quotaUnit : quotaUnit // ignore: cast_nullable_to_non_nullable
as QuotaUnit?,quotaUsed: freezed == quotaUsed ? _self.quotaUsed : quotaUsed // ignore: cast_nullable_to_non_nullable
as int?,quotaTotal: freezed == quotaTotal ? _self.quotaTotal : quotaTotal // ignore: cast_nullable_to_non_nullable
as int?,quotaCurrency: freezed == quotaCurrency ? _self.quotaCurrency : quotaCurrency // ignore: cast_nullable_to_non_nullable
as String?,reminderOffsets: freezed == reminderOffsets ? _self._reminderOffsets : reminderOffsets // ignore: cast_nullable_to_non_nullable
as List<int>?,note: freezed == note ? _self.note : note // ignore: cast_nullable_to_non_nullable
as String?,editedFields: null == editedFields ? _self._editedFields : editedFields // ignore: cast_nullable_to_non_nullable
as Set<String>,
  ));
}

/// Create a copy of SubscriptionDraft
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
