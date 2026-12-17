// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sync_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SyncState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SyncState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SyncState()';
}


}

/// @nodoc
class $SyncStateCopyWith<$Res>  {
$SyncStateCopyWith(SyncState _, $Res Function(SyncState) __);
}


/// Adds pattern-matching-related methods to [SyncState].
extension SyncStatePatterns on SyncState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( SyncSignedOut value)?  signedOut,TResult Function( SyncIdle value)?  idle,TResult Function( SyncSyncing value)?  syncing,TResult Function( SyncError value)?  error,TResult Function( SyncCloudUnavailable value)?  cloudUnavailable,required TResult orElse(),}){
final _that = this;
switch (_that) {
case SyncSignedOut() when signedOut != null:
return signedOut(_that);case SyncIdle() when idle != null:
return idle(_that);case SyncSyncing() when syncing != null:
return syncing(_that);case SyncError() when error != null:
return error(_that);case SyncCloudUnavailable() when cloudUnavailable != null:
return cloudUnavailable(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( SyncSignedOut value)  signedOut,required TResult Function( SyncIdle value)  idle,required TResult Function( SyncSyncing value)  syncing,required TResult Function( SyncError value)  error,required TResult Function( SyncCloudUnavailable value)  cloudUnavailable,}){
final _that = this;
switch (_that) {
case SyncSignedOut():
return signedOut(_that);case SyncIdle():
return idle(_that);case SyncSyncing():
return syncing(_that);case SyncError():
return error(_that);case SyncCloudUnavailable():
return cloudUnavailable(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( SyncSignedOut value)?  signedOut,TResult? Function( SyncIdle value)?  idle,TResult? Function( SyncSyncing value)?  syncing,TResult? Function( SyncError value)?  error,TResult? Function( SyncCloudUnavailable value)?  cloudUnavailable,}){
final _that = this;
switch (_that) {
case SyncSignedOut() when signedOut != null:
return signedOut(_that);case SyncIdle() when idle != null:
return idle(_that);case SyncSyncing() when syncing != null:
return syncing(_that);case SyncError() when error != null:
return error(_that);case SyncCloudUnavailable() when cloudUnavailable != null:
return cloudUnavailable(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  signedOut,TResult Function()?  idle,TResult Function()?  syncing,TResult Function( String message)?  error,TResult Function()?  cloudUnavailable,required TResult orElse(),}) {final _that = this;
switch (_that) {
case SyncSignedOut() when signedOut != null:
return signedOut();case SyncIdle() when idle != null:
return idle();case SyncSyncing() when syncing != null:
return syncing();case SyncError() when error != null:
return error(_that.message);case SyncCloudUnavailable() when cloudUnavailable != null:
return cloudUnavailable();case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  signedOut,required TResult Function()  idle,required TResult Function()  syncing,required TResult Function( String message)  error,required TResult Function()  cloudUnavailable,}) {final _that = this;
switch (_that) {
case SyncSignedOut():
return signedOut();case SyncIdle():
return idle();case SyncSyncing():
return syncing();case SyncError():
return error(_that.message);case SyncCloudUnavailable():
return cloudUnavailable();}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  signedOut,TResult? Function()?  idle,TResult? Function()?  syncing,TResult? Function( String message)?  error,TResult? Function()?  cloudUnavailable,}) {final _that = this;
switch (_that) {
case SyncSignedOut() when signedOut != null:
return signedOut();case SyncIdle() when idle != null:
return idle();case SyncSyncing() when syncing != null:
return syncing();case SyncError() when error != null:
return error(_that.message);case SyncCloudUnavailable() when cloudUnavailable != null:
return cloudUnavailable();case _:
  return null;

}
}

}

/// @nodoc


class SyncSignedOut implements SyncState {
  const SyncSignedOut();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SyncSignedOut);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SyncState.signedOut()';
}


}




/// @nodoc


class SyncIdle implements SyncState {
  const SyncIdle();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SyncIdle);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SyncState.idle()';
}


}




/// @nodoc


class SyncSyncing implements SyncState {
  const SyncSyncing();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SyncSyncing);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SyncState.syncing()';
}


}




/// @nodoc


class SyncError implements SyncState {
  const SyncError(this.message);
  

 final  String message;

/// Create a copy of SyncState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SyncErrorCopyWith<SyncError> get copyWith => _$SyncErrorCopyWithImpl<SyncError>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SyncError&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode {
    return Object.hash(runtimeType,message);
}

@override
String toString() {
    return 'SyncState.error(message: $message)';
}


}

/// @nodoc
abstract mixin class $SyncErrorCopyWith<$Res> implements $SyncStateCopyWith<$Res> {
  factory $SyncErrorCopyWith(SyncError value, $Res Function(SyncError) _then) = _$SyncErrorCopyWithImpl;
@useResult
$Res call({
 String message
});




}
/// @nodoc
class _$SyncErrorCopyWithImpl<$Res>
    implements $SyncErrorCopyWith<$Res> {
  _$SyncErrorCopyWithImpl(this._self, this._then);

  final SyncError _self;
  final $Res Function(SyncError) _then;

/// Create a copy of SyncState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? message = null,}) {
  return _then(SyncError(
null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class SyncCloudUnavailable implements SyncState {
  const SyncCloudUnavailable();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SyncCloudUnavailable);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SyncState.cloudUnavailable()';
}


}




// dart format on
