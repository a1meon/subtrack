// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'field_conflict.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$FieldConflict {

 String get subscriptionId;/// Field name as used in `Subscription.manualFields`, e.g. `planName`.
 String get field; Object? get currentValue; Object? get readValue;
/// Create a copy of FieldConflict
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FieldConflictCopyWith<FieldConflict> get copyWith => _$FieldConflictCopyWithImpl<FieldConflict>(this as FieldConflict, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as FieldConflict;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FieldConflict&&(identical(other.subscriptionId, _this.subscriptionId) || other.subscriptionId == _this.subscriptionId)&&(identical(other.field, _this.field) || other.field == _this.field)&&const DeepCollectionEquality().equals(other.currentValue, _this.currentValue)&&const DeepCollectionEquality().equals(other.readValue, _this.readValue));
}


@override
int get hashCode {
  final _this = this as FieldConflict;
  return Object.hash(runtimeType,_this.subscriptionId,_this.field,const DeepCollectionEquality().hash(_this.currentValue),const DeepCollectionEquality().hash(_this.readValue));
}

@override
String toString() {
  final _this = this as FieldConflict;
  return 'FieldConflict(subscriptionId: ${_this.subscriptionId}, field: ${_this.field}, currentValue: ${_this.currentValue}, readValue: ${_this.readValue})';
}


}

/// @nodoc
abstract mixin class $FieldConflictCopyWith<$Res>  {
  factory $FieldConflictCopyWith(FieldConflict value, $Res Function(FieldConflict) _then) = _$FieldConflictCopyWithImpl;
@useResult
$Res call({
 String subscriptionId, String field, Object? currentValue, Object? readValue
});




}
/// @nodoc
class _$FieldConflictCopyWithImpl<$Res>
    implements $FieldConflictCopyWith<$Res> {
  _$FieldConflictCopyWithImpl(this._self, this._then);

  final FieldConflict _self;
  final $Res Function(FieldConflict) _then;

/// Create a copy of FieldConflict
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? subscriptionId = null,Object? field = null,Object? currentValue = freezed,Object? readValue = freezed,}) {
  return _then(FieldConflict(
subscriptionId: null == subscriptionId ? _self.subscriptionId : subscriptionId // ignore: cast_nullable_to_non_nullable
as String,field: null == field ? _self.field : field // ignore: cast_nullable_to_non_nullable
as String,currentValue: freezed == currentValue ? _self.currentValue : currentValue ,readValue: freezed == readValue ? _self.readValue : readValue ,
  ));
}

}


/// Adds pattern-matching-related methods to [FieldConflict].
extension FieldConflictPatterns on FieldConflict {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FieldConflict value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FieldConflict() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FieldConflict value)  $default,){
final _that = this;
switch (_that) {
case _FieldConflict():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FieldConflict value)?  $default,){
final _that = this;
switch (_that) {
case _FieldConflict() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String subscriptionId,  String field,  Object? currentValue,  Object? readValue)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FieldConflict() when $default != null:
return $default(_that.subscriptionId,_that.field,_that.currentValue,_that.readValue);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String subscriptionId,  String field,  Object? currentValue,  Object? readValue)  $default,) {final _that = this;
switch (_that) {
case _FieldConflict():
return $default(_that.subscriptionId,_that.field,_that.currentValue,_that.readValue);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String subscriptionId,  String field,  Object? currentValue,  Object? readValue)?  $default,) {final _that = this;
switch (_that) {
case _FieldConflict() when $default != null:
return $default(_that.subscriptionId,_that.field,_that.currentValue,_that.readValue);case _:
  return null;

}
}

}

/// @nodoc


class _FieldConflict implements FieldConflict {
  const _FieldConflict({required this.subscriptionId, required this.field, required this.currentValue, required this.readValue});
  

@override final  String subscriptionId;
/// Field name as used in `Subscription.manualFields`, e.g. `planName`.
@override final  String field;
@override final  Object? currentValue;
@override final  Object? readValue;

/// Create a copy of FieldConflict
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FieldConflictCopyWith<_FieldConflict> get copyWith => __$FieldConflictCopyWithImpl<_FieldConflict>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FieldConflict&&(identical(other.subscriptionId, subscriptionId) || other.subscriptionId == subscriptionId)&&(identical(other.field, field) || other.field == field)&&const DeepCollectionEquality().equals(other.currentValue, currentValue)&&const DeepCollectionEquality().equals(other.readValue, readValue));
}


@override
int get hashCode {
    return Object.hash(runtimeType,subscriptionId,field,const DeepCollectionEquality().hash(currentValue),const DeepCollectionEquality().hash(readValue));
}

@override
String toString() {
    return 'FieldConflict(subscriptionId: $subscriptionId, field: $field, currentValue: $currentValue, readValue: $readValue)';
}


}

/// @nodoc
abstract mixin class _$FieldConflictCopyWith<$Res> implements $FieldConflictCopyWith<$Res> {
  factory _$FieldConflictCopyWith(_FieldConflict value, $Res Function(_FieldConflict) _then) = __$FieldConflictCopyWithImpl;
@override @useResult
$Res call({
 String subscriptionId, String field, Object? currentValue, Object? readValue
});




}
/// @nodoc
class __$FieldConflictCopyWithImpl<$Res>
    implements _$FieldConflictCopyWith<$Res> {
  __$FieldConflictCopyWithImpl(this._self, this._then);

  final _FieldConflict _self;
  final $Res Function(_FieldConflict) _then;

/// Create a copy of FieldConflict
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? subscriptionId = null,Object? field = null,Object? currentValue = freezed,Object? readValue = freezed,}) {
  return _then(_FieldConflict(
subscriptionId: null == subscriptionId ? _self.subscriptionId : subscriptionId // ignore: cast_nullable_to_non_nullable
as String,field: null == field ? _self.field : field // ignore: cast_nullable_to_non_nullable
as String,currentValue: freezed == currentValue ? _self.currentValue : currentValue ,readValue: freezed == readValue ? _self.readValue : readValue ,
  ));
}


}

// dart format on
