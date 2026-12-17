// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'read_result.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ReadResult {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ReadResult);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'ReadResult()';
}


}

/// @nodoc
class $ReadResultCopyWith<$Res>  {
$ReadResultCopyWith(ReadResult _, $Res Function(ReadResult) __);
}


/// Adds pattern-matching-related methods to [ReadResult].
extension ReadResultPatterns on ReadResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( ReadOk value)?  ok,TResult Function( ReadNeedsLogin value)?  needsLogin,TResult Function( ReadRuleError value)?  ruleError,TResult Function( ReadUnsupported value)?  unsupported,TResult Function( ReadNoSubscription value)?  noSubscription,required TResult orElse(),}){
final _that = this;
switch (_that) {
case ReadOk() when ok != null:
return ok(_that);case ReadNeedsLogin() when needsLogin != null:
return needsLogin(_that);case ReadRuleError() when ruleError != null:
return ruleError(_that);case ReadUnsupported() when unsupported != null:
return unsupported(_that);case ReadNoSubscription() when noSubscription != null:
return noSubscription(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( ReadOk value)  ok,required TResult Function( ReadNeedsLogin value)  needsLogin,required TResult Function( ReadRuleError value)  ruleError,required TResult Function( ReadUnsupported value)  unsupported,required TResult Function( ReadNoSubscription value)  noSubscription,}){
final _that = this;
switch (_that) {
case ReadOk():
return ok(_that);case ReadNeedsLogin():
return needsLogin(_that);case ReadRuleError():
return ruleError(_that);case ReadUnsupported():
return unsupported(_that);case ReadNoSubscription():
return noSubscription(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( ReadOk value)?  ok,TResult? Function( ReadNeedsLogin value)?  needsLogin,TResult? Function( ReadRuleError value)?  ruleError,TResult? Function( ReadUnsupported value)?  unsupported,TResult? Function( ReadNoSubscription value)?  noSubscription,}){
final _that = this;
switch (_that) {
case ReadOk() when ok != null:
return ok(_that);case ReadNeedsLogin() when needsLogin != null:
return needsLogin(_that);case ReadRuleError() when ruleError != null:
return ruleError(_that);case ReadUnsupported() when unsupported != null:
return unsupported(_that);case ReadNoSubscription() when noSubscription != null:
return noSubscription(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( SubscriptionSnapshot snapshot)?  ok,TResult Function()?  needsLogin,TResult Function( String stepId,  String message)?  ruleError,TResult Function()?  unsupported,TResult Function()?  noSubscription,required TResult orElse(),}) {final _that = this;
switch (_that) {
case ReadOk() when ok != null:
return ok(_that.snapshot);case ReadNeedsLogin() when needsLogin != null:
return needsLogin();case ReadRuleError() when ruleError != null:
return ruleError(_that.stepId,_that.message);case ReadUnsupported() when unsupported != null:
return unsupported();case ReadNoSubscription() when noSubscription != null:
return noSubscription();case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( SubscriptionSnapshot snapshot)  ok,required TResult Function()  needsLogin,required TResult Function( String stepId,  String message)  ruleError,required TResult Function()  unsupported,required TResult Function()  noSubscription,}) {final _that = this;
switch (_that) {
case ReadOk():
return ok(_that.snapshot);case ReadNeedsLogin():
return needsLogin();case ReadRuleError():
return ruleError(_that.stepId,_that.message);case ReadUnsupported():
return unsupported();case ReadNoSubscription():
return noSubscription();}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( SubscriptionSnapshot snapshot)?  ok,TResult? Function()?  needsLogin,TResult? Function( String stepId,  String message)?  ruleError,TResult? Function()?  unsupported,TResult? Function()?  noSubscription,}) {final _that = this;
switch (_that) {
case ReadOk() when ok != null:
return ok(_that.snapshot);case ReadNeedsLogin() when needsLogin != null:
return needsLogin();case ReadRuleError() when ruleError != null:
return ruleError(_that.stepId,_that.message);case ReadUnsupported() when unsupported != null:
return unsupported();case ReadNoSubscription() when noSubscription != null:
return noSubscription();case _:
  return null;

}
}

}

/// @nodoc


class ReadOk implements ReadResult {
  const ReadOk(this.snapshot);
  

 final  SubscriptionSnapshot snapshot;

/// Create a copy of ReadResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReadOkCopyWith<ReadOk> get copyWith => _$ReadOkCopyWithImpl<ReadOk>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ReadOk&&(identical(other.snapshot, snapshot) || other.snapshot == snapshot));
}


@override
int get hashCode {
    return Object.hash(runtimeType,snapshot);
}

@override
String toString() {
    return 'ReadResult.ok(snapshot: $snapshot)';
}


}

/// @nodoc
abstract mixin class $ReadOkCopyWith<$Res> implements $ReadResultCopyWith<$Res> {
  factory $ReadOkCopyWith(ReadOk value, $Res Function(ReadOk) _then) = _$ReadOkCopyWithImpl;
@useResult
$Res call({
 SubscriptionSnapshot snapshot
});


$SubscriptionSnapshotCopyWith<$Res> get snapshot;

}
/// @nodoc
class _$ReadOkCopyWithImpl<$Res>
    implements $ReadOkCopyWith<$Res> {
  _$ReadOkCopyWithImpl(this._self, this._then);

  final ReadOk _self;
  final $Res Function(ReadOk) _then;

/// Create a copy of ReadResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? snapshot = null,}) {
  return _then(ReadOk(
null == snapshot ? _self.snapshot : snapshot // ignore: cast_nullable_to_non_nullable
as SubscriptionSnapshot,
  ));
}

/// Create a copy of ReadResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SubscriptionSnapshotCopyWith<$Res> get snapshot {
  
  return $SubscriptionSnapshotCopyWith<$Res>(_self.snapshot, (value) {
    return _then(_self.copyWith(snapshot: value));
  });
}
}

/// @nodoc


class ReadNeedsLogin implements ReadResult {
  const ReadNeedsLogin();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ReadNeedsLogin);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'ReadResult.needsLogin()';
}


}




/// @nodoc


class ReadRuleError implements ReadResult {
  const ReadRuleError({required this.stepId, required this.message});
  

 final  String stepId;
 final  String message;

/// Create a copy of ReadResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReadRuleErrorCopyWith<ReadRuleError> get copyWith => _$ReadRuleErrorCopyWithImpl<ReadRuleError>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ReadRuleError&&(identical(other.stepId, stepId) || other.stepId == stepId)&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode {
    return Object.hash(runtimeType,stepId,message);
}

@override
String toString() {
    return 'ReadResult.ruleError(stepId: $stepId, message: $message)';
}


}

/// @nodoc
abstract mixin class $ReadRuleErrorCopyWith<$Res> implements $ReadResultCopyWith<$Res> {
  factory $ReadRuleErrorCopyWith(ReadRuleError value, $Res Function(ReadRuleError) _then) = _$ReadRuleErrorCopyWithImpl;
@useResult
$Res call({
 String stepId, String message
});




}
/// @nodoc
class _$ReadRuleErrorCopyWithImpl<$Res>
    implements $ReadRuleErrorCopyWith<$Res> {
  _$ReadRuleErrorCopyWithImpl(this._self, this._then);

  final ReadRuleError _self;
  final $Res Function(ReadRuleError) _then;

/// Create a copy of ReadResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? stepId = null,Object? message = null,}) {
  return _then(ReadRuleError(
stepId: null == stepId ? _self.stepId : stepId // ignore: cast_nullable_to_non_nullable
as String,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class ReadUnsupported implements ReadResult {
  const ReadUnsupported();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ReadUnsupported);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'ReadResult.unsupported()';
}


}




/// @nodoc


class ReadNoSubscription implements ReadResult {
  const ReadNoSubscription();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ReadNoSubscription);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'ReadResult.noSubscription()';
}


}




// dart format on
