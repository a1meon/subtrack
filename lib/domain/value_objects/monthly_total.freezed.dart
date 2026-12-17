// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'monthly_total.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MonthlyTotal {

 Money get total; int get subscriptionCount;
/// Create a copy of MonthlyTotal
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MonthlyTotalCopyWith<MonthlyTotal> get copyWith => _$MonthlyTotalCopyWithImpl<MonthlyTotal>(this as MonthlyTotal, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MonthlyTotal;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MonthlyTotal&&(identical(other.total, _this.total) || other.total == _this.total)&&(identical(other.subscriptionCount, _this.subscriptionCount) || other.subscriptionCount == _this.subscriptionCount));
}


@override
int get hashCode {
  final _this = this as MonthlyTotal;
  return Object.hash(runtimeType,_this.total,_this.subscriptionCount);
}

@override
String toString() {
  final _this = this as MonthlyTotal;
  return 'MonthlyTotal(total: ${_this.total}, subscriptionCount: ${_this.subscriptionCount})';
}


}

/// @nodoc
abstract mixin class $MonthlyTotalCopyWith<$Res>  {
  factory $MonthlyTotalCopyWith(MonthlyTotal value, $Res Function(MonthlyTotal) _then) = _$MonthlyTotalCopyWithImpl;
@useResult
$Res call({
 Money total, int subscriptionCount
});


$MoneyCopyWith<$Res> get total;

}
/// @nodoc
class _$MonthlyTotalCopyWithImpl<$Res>
    implements $MonthlyTotalCopyWith<$Res> {
  _$MonthlyTotalCopyWithImpl(this._self, this._then);

  final MonthlyTotal _self;
  final $Res Function(MonthlyTotal) _then;

/// Create a copy of MonthlyTotal
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? total = null,Object? subscriptionCount = null,}) {
  return _then(MonthlyTotal(
total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as Money,subscriptionCount: null == subscriptionCount ? _self.subscriptionCount : subscriptionCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}
/// Create a copy of MonthlyTotal
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MoneyCopyWith<$Res> get total {
  
  return $MoneyCopyWith<$Res>(_self.total, (value) {
    return _then(_self.copyWith(total: value));
  });
}
}


/// Adds pattern-matching-related methods to [MonthlyTotal].
extension MonthlyTotalPatterns on MonthlyTotal {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MonthlyTotal value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MonthlyTotal() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MonthlyTotal value)  $default,){
final _that = this;
switch (_that) {
case _MonthlyTotal():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MonthlyTotal value)?  $default,){
final _that = this;
switch (_that) {
case _MonthlyTotal() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Money total,  int subscriptionCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MonthlyTotal() when $default != null:
return $default(_that.total,_that.subscriptionCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Money total,  int subscriptionCount)  $default,) {final _that = this;
switch (_that) {
case _MonthlyTotal():
return $default(_that.total,_that.subscriptionCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Money total,  int subscriptionCount)?  $default,) {final _that = this;
switch (_that) {
case _MonthlyTotal() when $default != null:
return $default(_that.total,_that.subscriptionCount);case _:
  return null;

}
}

}

/// @nodoc


class _MonthlyTotal implements MonthlyTotal {
  const _MonthlyTotal({required this.total, required this.subscriptionCount});
  

@override final  Money total;
@override final  int subscriptionCount;

/// Create a copy of MonthlyTotal
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MonthlyTotalCopyWith<_MonthlyTotal> get copyWith => __$MonthlyTotalCopyWithImpl<_MonthlyTotal>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MonthlyTotal&&(identical(other.total, total) || other.total == total)&&(identical(other.subscriptionCount, subscriptionCount) || other.subscriptionCount == subscriptionCount));
}


@override
int get hashCode {
    return Object.hash(runtimeType,total,subscriptionCount);
}

@override
String toString() {
    return 'MonthlyTotal(total: $total, subscriptionCount: $subscriptionCount)';
}


}

/// @nodoc
abstract mixin class _$MonthlyTotalCopyWith<$Res> implements $MonthlyTotalCopyWith<$Res> {
  factory _$MonthlyTotalCopyWith(_MonthlyTotal value, $Res Function(_MonthlyTotal) _then) = __$MonthlyTotalCopyWithImpl;
@override @useResult
$Res call({
 Money total, int subscriptionCount
});


@override $MoneyCopyWith<$Res> get total;

}
/// @nodoc
class __$MonthlyTotalCopyWithImpl<$Res>
    implements _$MonthlyTotalCopyWith<$Res> {
  __$MonthlyTotalCopyWithImpl(this._self, this._then);

  final _MonthlyTotal _self;
  final $Res Function(_MonthlyTotal) _then;

/// Create a copy of MonthlyTotal
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? total = null,Object? subscriptionCount = null,}) {
  return _then(_MonthlyTotal(
total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as Money,subscriptionCount: null == subscriptionCount ? _self.subscriptionCount : subscriptionCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

/// Create a copy of MonthlyTotal
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MoneyCopyWith<$Res> get total {
  
  return $MoneyCopyWith<$Res>(_self.total, (value) {
    return _then(_self.copyWith(total: value));
  });
}
}

// dart format on
