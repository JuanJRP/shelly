// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'known_host.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$KnownHost {

 String get address; int get port; String get keyType; String get fingerprint;
/// Create a copy of KnownHost
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$KnownHostCopyWith<KnownHost> get copyWith => _$KnownHostCopyWithImpl<KnownHost>(this as KnownHost, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is KnownHost&&(identical(other.address, address) || other.address == address)&&(identical(other.port, port) || other.port == port)&&(identical(other.keyType, keyType) || other.keyType == keyType)&&(identical(other.fingerprint, fingerprint) || other.fingerprint == fingerprint));
}


@override
int get hashCode => Object.hash(runtimeType,address,port,keyType,fingerprint);

@override
String toString() {
  return 'KnownHost(address: $address, port: $port, keyType: $keyType, fingerprint: $fingerprint)';
}


}

/// @nodoc
abstract mixin class $KnownHostCopyWith<$Res>  {
  factory $KnownHostCopyWith(KnownHost value, $Res Function(KnownHost) _then) = _$KnownHostCopyWithImpl;
@useResult
$Res call({
 String address, int port, String keyType, String fingerprint
});




}
/// @nodoc
class _$KnownHostCopyWithImpl<$Res>
    implements $KnownHostCopyWith<$Res> {
  _$KnownHostCopyWithImpl(this._self, this._then);

  final KnownHost _self;
  final $Res Function(KnownHost) _then;

/// Create a copy of KnownHost
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? address = null,Object? port = null,Object? keyType = null,Object? fingerprint = null,}) {
  return _then(_self.copyWith(
address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,port: null == port ? _self.port : port // ignore: cast_nullable_to_non_nullable
as int,keyType: null == keyType ? _self.keyType : keyType // ignore: cast_nullable_to_non_nullable
as String,fingerprint: null == fingerprint ? _self.fingerprint : fingerprint // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [KnownHost].
extension KnownHostPatterns on KnownHost {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _KnownHost value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _KnownHost() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _KnownHost value)  $default,){
final _that = this;
switch (_that) {
case _KnownHost():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _KnownHost value)?  $default,){
final _that = this;
switch (_that) {
case _KnownHost() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String address,  int port,  String keyType,  String fingerprint)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _KnownHost() when $default != null:
return $default(_that.address,_that.port,_that.keyType,_that.fingerprint);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String address,  int port,  String keyType,  String fingerprint)  $default,) {final _that = this;
switch (_that) {
case _KnownHost():
return $default(_that.address,_that.port,_that.keyType,_that.fingerprint);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String address,  int port,  String keyType,  String fingerprint)?  $default,) {final _that = this;
switch (_that) {
case _KnownHost() when $default != null:
return $default(_that.address,_that.port,_that.keyType,_that.fingerprint);case _:
  return null;

}
}

}

/// @nodoc


class _KnownHost implements KnownHost {
  const _KnownHost({required this.address, required this.port, required this.keyType, required this.fingerprint});
  

@override final  String address;
@override final  int port;
@override final  String keyType;
@override final  String fingerprint;

/// Create a copy of KnownHost
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$KnownHostCopyWith<_KnownHost> get copyWith => __$KnownHostCopyWithImpl<_KnownHost>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _KnownHost&&(identical(other.address, address) || other.address == address)&&(identical(other.port, port) || other.port == port)&&(identical(other.keyType, keyType) || other.keyType == keyType)&&(identical(other.fingerprint, fingerprint) || other.fingerprint == fingerprint));
}


@override
int get hashCode => Object.hash(runtimeType,address,port,keyType,fingerprint);

@override
String toString() {
  return 'KnownHost(address: $address, port: $port, keyType: $keyType, fingerprint: $fingerprint)';
}


}

/// @nodoc
abstract mixin class _$KnownHostCopyWith<$Res> implements $KnownHostCopyWith<$Res> {
  factory _$KnownHostCopyWith(_KnownHost value, $Res Function(_KnownHost) _then) = __$KnownHostCopyWithImpl;
@override @useResult
$Res call({
 String address, int port, String keyType, String fingerprint
});




}
/// @nodoc
class __$KnownHostCopyWithImpl<$Res>
    implements _$KnownHostCopyWith<$Res> {
  __$KnownHostCopyWithImpl(this._self, this._then);

  final _KnownHost _self;
  final $Res Function(_KnownHost) _then;

/// Create a copy of KnownHost
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? address = null,Object? port = null,Object? keyType = null,Object? fingerprint = null,}) {
  return _then(_KnownHost(
address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,port: null == port ? _self.port : port // ignore: cast_nullable_to_non_nullable
as int,keyType: null == keyType ? _self.keyType : keyType // ignore: cast_nullable_to_non_nullable
as String,fingerprint: null == fingerprint ? _self.fingerprint : fingerprint // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
