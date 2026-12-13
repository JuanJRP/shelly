// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'ssh_key.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SshKey {

 String get id; String get name; KeyType get type; String get publicKey; String get privateKey; String get fingerprint;/// Offered on every connection and to servers with agent forwarding, like a key added with `ssh-add`.
 bool get inAgent;/// An OpenSSH user certificate for this key, the text of the `*-cert.pub` that `ssh-keygen -s` writes.
 String? get certificate;
/// Create a copy of SshKey
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SshKeyCopyWith<SshKey> get copyWith => _$SshKeyCopyWithImpl<SshKey>(this as SshKey, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SshKey&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.type, type) || other.type == type)&&(identical(other.publicKey, publicKey) || other.publicKey == publicKey)&&(identical(other.privateKey, privateKey) || other.privateKey == privateKey)&&(identical(other.fingerprint, fingerprint) || other.fingerprint == fingerprint)&&(identical(other.inAgent, inAgent) || other.inAgent == inAgent)&&(identical(other.certificate, certificate) || other.certificate == certificate));
}


@override
int get hashCode => Object.hash(runtimeType,id,name,type,publicKey,privateKey,fingerprint,inAgent,certificate);

@override
String toString() {
  return 'SshKey(id: $id, name: $name, type: $type, publicKey: $publicKey, privateKey: $privateKey, fingerprint: $fingerprint, inAgent: $inAgent, certificate: $certificate)';
}


}

/// @nodoc
abstract mixin class $SshKeyCopyWith<$Res>  {
  factory $SshKeyCopyWith(SshKey value, $Res Function(SshKey) _then) = _$SshKeyCopyWithImpl;
@useResult
$Res call({
 String id, String name, KeyType type, String publicKey, String privateKey, String fingerprint, bool inAgent, String? certificate
});




}
/// @nodoc
class _$SshKeyCopyWithImpl<$Res>
    implements $SshKeyCopyWith<$Res> {
  _$SshKeyCopyWithImpl(this._self, this._then);

  final SshKey _self;
  final $Res Function(SshKey) _then;

/// Create a copy of SshKey
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? type = null,Object? publicKey = null,Object? privateKey = null,Object? fingerprint = null,Object? inAgent = null,Object? certificate = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as KeyType,publicKey: null == publicKey ? _self.publicKey : publicKey // ignore: cast_nullable_to_non_nullable
as String,privateKey: null == privateKey ? _self.privateKey : privateKey // ignore: cast_nullable_to_non_nullable
as String,fingerprint: null == fingerprint ? _self.fingerprint : fingerprint // ignore: cast_nullable_to_non_nullable
as String,inAgent: null == inAgent ? _self.inAgent : inAgent // ignore: cast_nullable_to_non_nullable
as bool,certificate: freezed == certificate ? _self.certificate : certificate // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [SshKey].
extension SshKeyPatterns on SshKey {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SshKey value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SshKey() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SshKey value)  $default,){
final _that = this;
switch (_that) {
case _SshKey():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SshKey value)?  $default,){
final _that = this;
switch (_that) {
case _SshKey() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  KeyType type,  String publicKey,  String privateKey,  String fingerprint,  bool inAgent,  String? certificate)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SshKey() when $default != null:
return $default(_that.id,_that.name,_that.type,_that.publicKey,_that.privateKey,_that.fingerprint,_that.inAgent,_that.certificate);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  KeyType type,  String publicKey,  String privateKey,  String fingerprint,  bool inAgent,  String? certificate)  $default,) {final _that = this;
switch (_that) {
case _SshKey():
return $default(_that.id,_that.name,_that.type,_that.publicKey,_that.privateKey,_that.fingerprint,_that.inAgent,_that.certificate);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  KeyType type,  String publicKey,  String privateKey,  String fingerprint,  bool inAgent,  String? certificate)?  $default,) {final _that = this;
switch (_that) {
case _SshKey() when $default != null:
return $default(_that.id,_that.name,_that.type,_that.publicKey,_that.privateKey,_that.fingerprint,_that.inAgent,_that.certificate);case _:
  return null;

}
}

}

/// @nodoc


class _SshKey implements SshKey {
  const _SshKey({required this.id, required this.name, required this.type, required this.publicKey, required this.privateKey, required this.fingerprint, this.inAgent = false, this.certificate});
  

@override final  String id;
@override final  String name;
@override final  KeyType type;
@override final  String publicKey;
@override final  String privateKey;
@override final  String fingerprint;
/// Offered on every connection and to servers with agent forwarding, like a key added with `ssh-add`.
@override@JsonKey() final  bool inAgent;
/// An OpenSSH user certificate for this key, the text of the `*-cert.pub` that `ssh-keygen -s` writes.
@override final  String? certificate;

/// Create a copy of SshKey
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SshKeyCopyWith<_SshKey> get copyWith => __$SshKeyCopyWithImpl<_SshKey>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SshKey&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.type, type) || other.type == type)&&(identical(other.publicKey, publicKey) || other.publicKey == publicKey)&&(identical(other.privateKey, privateKey) || other.privateKey == privateKey)&&(identical(other.fingerprint, fingerprint) || other.fingerprint == fingerprint)&&(identical(other.inAgent, inAgent) || other.inAgent == inAgent)&&(identical(other.certificate, certificate) || other.certificate == certificate));
}


@override
int get hashCode => Object.hash(runtimeType,id,name,type,publicKey,privateKey,fingerprint,inAgent,certificate);

@override
String toString() {
  return 'SshKey(id: $id, name: $name, type: $type, publicKey: $publicKey, privateKey: $privateKey, fingerprint: $fingerprint, inAgent: $inAgent, certificate: $certificate)';
}


}

/// @nodoc
abstract mixin class _$SshKeyCopyWith<$Res> implements $SshKeyCopyWith<$Res> {
  factory _$SshKeyCopyWith(_SshKey value, $Res Function(_SshKey) _then) = __$SshKeyCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, KeyType type, String publicKey, String privateKey, String fingerprint, bool inAgent, String? certificate
});




}
/// @nodoc
class __$SshKeyCopyWithImpl<$Res>
    implements _$SshKeyCopyWith<$Res> {
  __$SshKeyCopyWithImpl(this._self, this._then);

  final _SshKey _self;
  final $Res Function(_SshKey) _then;

/// Create a copy of SshKey
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? type = null,Object? publicKey = null,Object? privateKey = null,Object? fingerprint = null,Object? inAgent = null,Object? certificate = freezed,}) {
  return _then(_SshKey(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as KeyType,publicKey: null == publicKey ? _self.publicKey : publicKey // ignore: cast_nullable_to_non_nullable
as String,privateKey: null == privateKey ? _self.privateKey : privateKey // ignore: cast_nullable_to_non_nullable
as String,fingerprint: null == fingerprint ? _self.fingerprint : fingerprint // ignore: cast_nullable_to_non_nullable
as String,inAgent: null == inAgent ? _self.inAgent : inAgent // ignore: cast_nullable_to_non_nullable
as bool,certificate: freezed == certificate ? _self.certificate : certificate // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
