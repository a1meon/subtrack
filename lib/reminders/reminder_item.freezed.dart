// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'reminder_item.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ReminderItem {

 String get subscriptionId;/// The due date this reminder is about (may be a later period than
/// `nextDueDate` for auto-renewing subscriptions).
 LocalDate get dueDate;/// Days before [dueDate]; 0 = due day.
 int get offsetDays;/// Local wall-clock time on the device.
 DateTime get fireAt;
/// Create a copy of ReminderItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReminderItemCopyWith<ReminderItem> get copyWith => _$ReminderItemCopyWithImpl<ReminderItem>(this as ReminderItem, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ReminderItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ReminderItem&&(identical(other.subscriptionId, _this.subscriptionId) || other.subscriptionId == _this.subscriptionId)&&(identical(other.dueDate, _this.dueDate) || other.dueDate == _this.dueDate)&&(identical(other.offsetDays, _this.offsetDays) || other.offsetDays == _this.offsetDays)&&(identical(other.fireAt, _this.fireAt) || other.fireAt == _this.fireAt));
}


@override
int get hashCode {
  final _this = this as ReminderItem;
  return Object.hash(runtimeType,_this.subscriptionId,_this.dueDate,_this.offsetDays,_this.fireAt);
}

@override
String toString() {
  final _this = this as ReminderItem;
  return 'ReminderItem(subscriptionId: ${_this.subscriptionId}, dueDate: ${_this.dueDate}, offsetDays: ${_this.offsetDays}, fireAt: ${_this.fireAt})';
}


}

/// @nodoc
abstract mixin class $ReminderItemCopyWith<$Res>  {
  factory $ReminderItemCopyWith(ReminderItem value, $Res Function(ReminderItem) _then) = _$ReminderItemCopyWithImpl;
@useResult
$Res call({
 String subscriptionId, LocalDate dueDate, int offsetDays, DateTime fireAt
});




}
/// @nodoc
class _$ReminderItemCopyWithImpl<$Res>
    implements $ReminderItemCopyWith<$Res> {
  _$ReminderItemCopyWithImpl(this._self, this._then);

  final ReminderItem _self;
  final $Res Function(ReminderItem) _then;

/// Create a copy of ReminderItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? subscriptionId = null,Object? dueDate = null,Object? offsetDays = null,Object? fireAt = null,}) {
  return _then(ReminderItem(
subscriptionId: null == subscriptionId ? _self.subscriptionId : subscriptionId // ignore: cast_nullable_to_non_nullable
as String,dueDate: null == dueDate ? _self.dueDate : dueDate // ignore: cast_nullable_to_non_nullable
as LocalDate,offsetDays: null == offsetDays ? _self.offsetDays : offsetDays // ignore: cast_nullable_to_non_nullable
as int,fireAt: null == fireAt ? _self.fireAt : fireAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [ReminderItem].
extension ReminderItemPatterns on ReminderItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ReminderItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ReminderItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ReminderItem value)  $default,){
final _that = this;
switch (_that) {
case _ReminderItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ReminderItem value)?  $default,){
final _that = this;
switch (_that) {
case _ReminderItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String subscriptionId,  LocalDate dueDate,  int offsetDays,  DateTime fireAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ReminderItem() when $default != null:
return $default(_that.subscriptionId,_that.dueDate,_that.offsetDays,_that.fireAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String subscriptionId,  LocalDate dueDate,  int offsetDays,  DateTime fireAt)  $default,) {final _that = this;
switch (_that) {
case _ReminderItem():
return $default(_that.subscriptionId,_that.dueDate,_that.offsetDays,_that.fireAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String subscriptionId,  LocalDate dueDate,  int offsetDays,  DateTime fireAt)?  $default,) {final _that = this;
switch (_that) {
case _ReminderItem() when $default != null:
return $default(_that.subscriptionId,_that.dueDate,_that.offsetDays,_that.fireAt);case _:
  return null;

}
}

}

/// @nodoc


class _ReminderItem implements ReminderItem {
  const _ReminderItem({required this.subscriptionId, required this.dueDate, required this.offsetDays, required this.fireAt});
  

@override final  String subscriptionId;
/// The due date this reminder is about (may be a later period than
/// `nextDueDate` for auto-renewing subscriptions).
@override final  LocalDate dueDate;
/// Days before [dueDate]; 0 = due day.
@override final  int offsetDays;
/// Local wall-clock time on the device.
@override final  DateTime fireAt;

/// Create a copy of ReminderItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ReminderItemCopyWith<_ReminderItem> get copyWith => __$ReminderItemCopyWithImpl<_ReminderItem>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ReminderItem&&(identical(other.subscriptionId, subscriptionId) || other.subscriptionId == subscriptionId)&&(identical(other.dueDate, dueDate) || other.dueDate == dueDate)&&(identical(other.offsetDays, offsetDays) || other.offsetDays == offsetDays)&&(identical(other.fireAt, fireAt) || other.fireAt == fireAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,subscriptionId,dueDate,offsetDays,fireAt);
}

@override
String toString() {
    return 'ReminderItem(subscriptionId: $subscriptionId, dueDate: $dueDate, offsetDays: $offsetDays, fireAt: $fireAt)';
}


}

/// @nodoc
abstract mixin class _$ReminderItemCopyWith<$Res> implements $ReminderItemCopyWith<$Res> {
  factory _$ReminderItemCopyWith(_ReminderItem value, $Res Function(_ReminderItem) _then) = __$ReminderItemCopyWithImpl;
@override @useResult
$Res call({
 String subscriptionId, LocalDate dueDate, int offsetDays, DateTime fireAt
});




}
/// @nodoc
class __$ReminderItemCopyWithImpl<$Res>
    implements _$ReminderItemCopyWith<$Res> {
  __$ReminderItemCopyWithImpl(this._self, this._then);

  final _ReminderItem _self;
  final $Res Function(_ReminderItem) _then;

/// Create a copy of ReminderItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? subscriptionId = null,Object? dueDate = null,Object? offsetDays = null,Object? fireAt = null,}) {
  return _then(_ReminderItem(
subscriptionId: null == subscriptionId ? _self.subscriptionId : subscriptionId // ignore: cast_nullable_to_non_nullable
as String,dueDate: null == dueDate ? _self.dueDate : dueDate // ignore: cast_nullable_to_non_nullable
as LocalDate,offsetDays: null == offsetDays ? _self.offsetDays : offsetDays // ignore: cast_nullable_to_non_nullable
as int,fireAt: null == fireAt ? _self.fireAt : fireAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
