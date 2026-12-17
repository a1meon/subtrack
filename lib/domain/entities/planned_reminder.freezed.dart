// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'planned_reminder.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PlannedReminder {

/// `hash(fireAt, sorted subscriptionIds)` as a positive 31-bit int.
 int get notificationId; DateTime get fireAt; List<String> get subscriptionIds;/// Totals per currency, for "共 $60.00".
 List<Money> get totals;
/// Create a copy of PlannedReminder
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlannedReminderCopyWith<PlannedReminder> get copyWith => _$PlannedReminderCopyWithImpl<PlannedReminder>(this as PlannedReminder, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PlannedReminder;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlannedReminder&&(identical(other.notificationId, _this.notificationId) || other.notificationId == _this.notificationId)&&(identical(other.fireAt, _this.fireAt) || other.fireAt == _this.fireAt)&&const DeepCollectionEquality().equals(other.subscriptionIds, _this.subscriptionIds)&&const DeepCollectionEquality().equals(other.totals, _this.totals));
}


@override
int get hashCode {
  final _this = this as PlannedReminder;
  return Object.hash(runtimeType,_this.notificationId,_this.fireAt,const DeepCollectionEquality().hash(_this.subscriptionIds),const DeepCollectionEquality().hash(_this.totals));
}

@override
String toString() {
  final _this = this as PlannedReminder;
  return 'PlannedReminder(notificationId: ${_this.notificationId}, fireAt: ${_this.fireAt}, subscriptionIds: ${_this.subscriptionIds}, totals: ${_this.totals})';
}


}

/// @nodoc
abstract mixin class $PlannedReminderCopyWith<$Res>  {
  factory $PlannedReminderCopyWith(PlannedReminder value, $Res Function(PlannedReminder) _then) = _$PlannedReminderCopyWithImpl;
@useResult
$Res call({
 int notificationId, DateTime fireAt, List<String> subscriptionIds, List<Money> totals
});




}
/// @nodoc
class _$PlannedReminderCopyWithImpl<$Res>
    implements $PlannedReminderCopyWith<$Res> {
  _$PlannedReminderCopyWithImpl(this._self, this._then);

  final PlannedReminder _self;
  final $Res Function(PlannedReminder) _then;

/// Create a copy of PlannedReminder
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? notificationId = null,Object? fireAt = null,Object? subscriptionIds = null,Object? totals = null,}) {
  return _then(PlannedReminder(
notificationId: null == notificationId ? _self.notificationId : notificationId // ignore: cast_nullable_to_non_nullable
as int,fireAt: null == fireAt ? _self.fireAt : fireAt // ignore: cast_nullable_to_non_nullable
as DateTime,subscriptionIds: null == subscriptionIds ? _self.subscriptionIds : subscriptionIds // ignore: cast_nullable_to_non_nullable
as List<String>,totals: null == totals ? _self.totals : totals // ignore: cast_nullable_to_non_nullable
as List<Money>,
  ));
}

}


/// Adds pattern-matching-related methods to [PlannedReminder].
extension PlannedReminderPatterns on PlannedReminder {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlannedReminder value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlannedReminder() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlannedReminder value)  $default,){
final _that = this;
switch (_that) {
case _PlannedReminder():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlannedReminder value)?  $default,){
final _that = this;
switch (_that) {
case _PlannedReminder() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int notificationId,  DateTime fireAt,  List<String> subscriptionIds,  List<Money> totals)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlannedReminder() when $default != null:
return $default(_that.notificationId,_that.fireAt,_that.subscriptionIds,_that.totals);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int notificationId,  DateTime fireAt,  List<String> subscriptionIds,  List<Money> totals)  $default,) {final _that = this;
switch (_that) {
case _PlannedReminder():
return $default(_that.notificationId,_that.fireAt,_that.subscriptionIds,_that.totals);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int notificationId,  DateTime fireAt,  List<String> subscriptionIds,  List<Money> totals)?  $default,) {final _that = this;
switch (_that) {
case _PlannedReminder() when $default != null:
return $default(_that.notificationId,_that.fireAt,_that.subscriptionIds,_that.totals);case _:
  return null;

}
}

}

/// @nodoc


class _PlannedReminder implements PlannedReminder {
  const _PlannedReminder({required this.notificationId, required this.fireAt, required  List<String> subscriptionIds, required  List<Money> totals}): _subscriptionIds = subscriptionIds,_totals = totals;
  

/// `hash(fireAt, sorted subscriptionIds)` as a positive 31-bit int.
@override final  int notificationId;
@override final  DateTime fireAt;
 final  List<String> _subscriptionIds;
@override List<String> get subscriptionIds {
  if (_subscriptionIds is EqualUnmodifiableListView) return _subscriptionIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_subscriptionIds);
}

/// Totals per currency, for "共 $60.00".
 final  List<Money> _totals;
/// Totals per currency, for "共 $60.00".
@override List<Money> get totals {
  if (_totals is EqualUnmodifiableListView) return _totals;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_totals);
}


/// Create a copy of PlannedReminder
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlannedReminderCopyWith<_PlannedReminder> get copyWith => __$PlannedReminderCopyWithImpl<_PlannedReminder>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlannedReminder&&(identical(other.notificationId, notificationId) || other.notificationId == notificationId)&&(identical(other.fireAt, fireAt) || other.fireAt == fireAt)&&const DeepCollectionEquality().equals(other.subscriptionIds, _subscriptionIds)&&const DeepCollectionEquality().equals(other.totals, _totals));
}


@override
int get hashCode {
    return Object.hash(runtimeType,notificationId,fireAt,const DeepCollectionEquality().hash(_subscriptionIds),const DeepCollectionEquality().hash(_totals));
}

@override
String toString() {
    return 'PlannedReminder(notificationId: $notificationId, fireAt: $fireAt, subscriptionIds: $subscriptionIds, totals: $totals)';
}


}

/// @nodoc
abstract mixin class _$PlannedReminderCopyWith<$Res> implements $PlannedReminderCopyWith<$Res> {
  factory _$PlannedReminderCopyWith(_PlannedReminder value, $Res Function(_PlannedReminder) _then) = __$PlannedReminderCopyWithImpl;
@override @useResult
$Res call({
 int notificationId, DateTime fireAt, List<String> subscriptionIds, List<Money> totals
});




}
/// @nodoc
class __$PlannedReminderCopyWithImpl<$Res>
    implements _$PlannedReminderCopyWith<$Res> {
  __$PlannedReminderCopyWithImpl(this._self, this._then);

  final _PlannedReminder _self;
  final $Res Function(_PlannedReminder) _then;

/// Create a copy of PlannedReminder
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? notificationId = null,Object? fireAt = null,Object? subscriptionIds = null,Object? totals = null,}) {
  return _then(_PlannedReminder(
notificationId: null == notificationId ? _self.notificationId : notificationId // ignore: cast_nullable_to_non_nullable
as int,fireAt: null == fireAt ? _self.fireAt : fireAt // ignore: cast_nullable_to_non_nullable
as DateTime,subscriptionIds: null == subscriptionIds ? _self._subscriptionIds : subscriptionIds // ignore: cast_nullable_to_non_nullable
as List<String>,totals: null == totals ? _self._totals : totals // ignore: cast_nullable_to_non_nullable
as List<Money>,
  ));
}


}

// dart format on
