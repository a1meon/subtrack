// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'subscription_view.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SubscriptionView {

 Subscription get subscription; Platform get platform; Account get account;/// Calendar days until `nextDueDate`; negative when overdue.
 int get daysLeft; AlertLevel get alertLevel;/// Monthly cost in `subscription.currency` minor units; null when the
/// price is unknown.
 int? get monthlyCostMinor;
/// Create a copy of SubscriptionView
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SubscriptionViewCopyWith<SubscriptionView> get copyWith => _$SubscriptionViewCopyWithImpl<SubscriptionView>(this as SubscriptionView, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SubscriptionView;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SubscriptionView&&(identical(other.subscription, _this.subscription) || other.subscription == _this.subscription)&&(identical(other.platform, _this.platform) || other.platform == _this.platform)&&(identical(other.account, _this.account) || other.account == _this.account)&&(identical(other.daysLeft, _this.daysLeft) || other.daysLeft == _this.daysLeft)&&(identical(other.alertLevel, _this.alertLevel) || other.alertLevel == _this.alertLevel)&&(identical(other.monthlyCostMinor, _this.monthlyCostMinor) || other.monthlyCostMinor == _this.monthlyCostMinor));
}


@override
int get hashCode {
  final _this = this as SubscriptionView;
  return Object.hash(runtimeType,_this.subscription,_this.platform,_this.account,_this.daysLeft,_this.alertLevel,_this.monthlyCostMinor);
}

@override
String toString() {
  final _this = this as SubscriptionView;
  return 'SubscriptionView(subscription: ${_this.subscription}, platform: ${_this.platform}, account: ${_this.account}, daysLeft: ${_this.daysLeft}, alertLevel: ${_this.alertLevel}, monthlyCostMinor: ${_this.monthlyCostMinor})';
}


}

/// @nodoc
abstract mixin class $SubscriptionViewCopyWith<$Res>  {
  factory $SubscriptionViewCopyWith(SubscriptionView value, $Res Function(SubscriptionView) _then) = _$SubscriptionViewCopyWithImpl;
@useResult
$Res call({
 Subscription subscription, Platform platform, Account account, int daysLeft, AlertLevel alertLevel, int? monthlyCostMinor
});


$SubscriptionCopyWith<$Res> get subscription;$PlatformCopyWith<$Res> get platform;$AccountCopyWith<$Res> get account;

}
/// @nodoc
class _$SubscriptionViewCopyWithImpl<$Res>
    implements $SubscriptionViewCopyWith<$Res> {
  _$SubscriptionViewCopyWithImpl(this._self, this._then);

  final SubscriptionView _self;
  final $Res Function(SubscriptionView) _then;

/// Create a copy of SubscriptionView
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? subscription = null,Object? platform = null,Object? account = null,Object? daysLeft = null,Object? alertLevel = null,Object? monthlyCostMinor = freezed,}) {
  return _then(SubscriptionView(
subscription: null == subscription ? _self.subscription : subscription // ignore: cast_nullable_to_non_nullable
as Subscription,platform: null == platform ? _self.platform : platform // ignore: cast_nullable_to_non_nullable
as Platform,account: null == account ? _self.account : account // ignore: cast_nullable_to_non_nullable
as Account,daysLeft: null == daysLeft ? _self.daysLeft : daysLeft // ignore: cast_nullable_to_non_nullable
as int,alertLevel: null == alertLevel ? _self.alertLevel : alertLevel // ignore: cast_nullable_to_non_nullable
as AlertLevel,monthlyCostMinor: freezed == monthlyCostMinor ? _self.monthlyCostMinor : monthlyCostMinor // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}
/// Create a copy of SubscriptionView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SubscriptionCopyWith<$Res> get subscription {
  
  return $SubscriptionCopyWith<$Res>(_self.subscription, (value) {
    return _then(_self.copyWith(subscription: value));
  });
}/// Create a copy of SubscriptionView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlatformCopyWith<$Res> get platform {
  
  return $PlatformCopyWith<$Res>(_self.platform, (value) {
    return _then(_self.copyWith(platform: value));
  });
}/// Create a copy of SubscriptionView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AccountCopyWith<$Res> get account {
  
  return $AccountCopyWith<$Res>(_self.account, (value) {
    return _then(_self.copyWith(account: value));
  });
}
}


/// Adds pattern-matching-related methods to [SubscriptionView].
extension SubscriptionViewPatterns on SubscriptionView {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SubscriptionView value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SubscriptionView() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SubscriptionView value)  $default,){
final _that = this;
switch (_that) {
case _SubscriptionView():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SubscriptionView value)?  $default,){
final _that = this;
switch (_that) {
case _SubscriptionView() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Subscription subscription,  Platform platform,  Account account,  int daysLeft,  AlertLevel alertLevel,  int? monthlyCostMinor)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SubscriptionView() when $default != null:
return $default(_that.subscription,_that.platform,_that.account,_that.daysLeft,_that.alertLevel,_that.monthlyCostMinor);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Subscription subscription,  Platform platform,  Account account,  int daysLeft,  AlertLevel alertLevel,  int? monthlyCostMinor)  $default,) {final _that = this;
switch (_that) {
case _SubscriptionView():
return $default(_that.subscription,_that.platform,_that.account,_that.daysLeft,_that.alertLevel,_that.monthlyCostMinor);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Subscription subscription,  Platform platform,  Account account,  int daysLeft,  AlertLevel alertLevel,  int? monthlyCostMinor)?  $default,) {final _that = this;
switch (_that) {
case _SubscriptionView() when $default != null:
return $default(_that.subscription,_that.platform,_that.account,_that.daysLeft,_that.alertLevel,_that.monthlyCostMinor);case _:
  return null;

}
}

}

/// @nodoc


class _SubscriptionView extends SubscriptionView {
  const _SubscriptionView({required this.subscription, required this.platform, required this.account, required this.daysLeft, required this.alertLevel, this.monthlyCostMinor}): super._();
  

@override final  Subscription subscription;
@override final  Platform platform;
@override final  Account account;
/// Calendar days until `nextDueDate`; negative when overdue.
@override final  int daysLeft;
@override final  AlertLevel alertLevel;
/// Monthly cost in `subscription.currency` minor units; null when the
/// price is unknown.
@override final  int? monthlyCostMinor;

/// Create a copy of SubscriptionView
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SubscriptionViewCopyWith<_SubscriptionView> get copyWith => __$SubscriptionViewCopyWithImpl<_SubscriptionView>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SubscriptionView&&(identical(other.subscription, subscription) || other.subscription == subscription)&&(identical(other.platform, platform) || other.platform == platform)&&(identical(other.account, account) || other.account == account)&&(identical(other.daysLeft, daysLeft) || other.daysLeft == daysLeft)&&(identical(other.alertLevel, alertLevel) || other.alertLevel == alertLevel)&&(identical(other.monthlyCostMinor, monthlyCostMinor) || other.monthlyCostMinor == monthlyCostMinor));
}


@override
int get hashCode {
    return Object.hash(runtimeType,subscription,platform,account,daysLeft,alertLevel,monthlyCostMinor);
}

@override
String toString() {
    return 'SubscriptionView(subscription: $subscription, platform: $platform, account: $account, daysLeft: $daysLeft, alertLevel: $alertLevel, monthlyCostMinor: $monthlyCostMinor)';
}


}

/// @nodoc
abstract mixin class _$SubscriptionViewCopyWith<$Res> implements $SubscriptionViewCopyWith<$Res> {
  factory _$SubscriptionViewCopyWith(_SubscriptionView value, $Res Function(_SubscriptionView) _then) = __$SubscriptionViewCopyWithImpl;
@override @useResult
$Res call({
 Subscription subscription, Platform platform, Account account, int daysLeft, AlertLevel alertLevel, int? monthlyCostMinor
});


@override $SubscriptionCopyWith<$Res> get subscription;@override $PlatformCopyWith<$Res> get platform;@override $AccountCopyWith<$Res> get account;

}
/// @nodoc
class __$SubscriptionViewCopyWithImpl<$Res>
    implements _$SubscriptionViewCopyWith<$Res> {
  __$SubscriptionViewCopyWithImpl(this._self, this._then);

  final _SubscriptionView _self;
  final $Res Function(_SubscriptionView) _then;

/// Create a copy of SubscriptionView
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? subscription = null,Object? platform = null,Object? account = null,Object? daysLeft = null,Object? alertLevel = null,Object? monthlyCostMinor = freezed,}) {
  return _then(_SubscriptionView(
subscription: null == subscription ? _self.subscription : subscription // ignore: cast_nullable_to_non_nullable
as Subscription,platform: null == platform ? _self.platform : platform // ignore: cast_nullable_to_non_nullable
as Platform,account: null == account ? _self.account : account // ignore: cast_nullable_to_non_nullable
as Account,daysLeft: null == daysLeft ? _self.daysLeft : daysLeft // ignore: cast_nullable_to_non_nullable
as int,alertLevel: null == alertLevel ? _self.alertLevel : alertLevel // ignore: cast_nullable_to_non_nullable
as AlertLevel,monthlyCostMinor: freezed == monthlyCostMinor ? _self.monthlyCostMinor : monthlyCostMinor // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

/// Create a copy of SubscriptionView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SubscriptionCopyWith<$Res> get subscription {
  
  return $SubscriptionCopyWith<$Res>(_self.subscription, (value) {
    return _then(_self.copyWith(subscription: value));
  });
}/// Create a copy of SubscriptionView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PlatformCopyWith<$Res> get platform {
  
  return $PlatformCopyWith<$Res>(_self.platform, (value) {
    return _then(_self.copyWith(platform: value));
  });
}/// Create a copy of SubscriptionView
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AccountCopyWith<$Res> get account {
  
  return $AccountCopyWith<$Res>(_self.account, (value) {
    return _then(_self.copyWith(account: value));
  });
}
}

// dart format on
