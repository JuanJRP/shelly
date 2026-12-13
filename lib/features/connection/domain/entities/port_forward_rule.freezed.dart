// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'port_forward_rule.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PortForwardRule {

 String get id; String get hostId; ForwardType get type; Port get bindPort; String get bindAddress; Hostname? get destinationHost; Port? get destinationPort;
/// Create a copy of PortForwardRule
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PortForwardRuleCopyWith<PortForwardRule> get copyWith => _$PortForwardRuleCopyWithImpl<PortForwardRule>(this as PortForwardRule, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PortForwardRule&&(identical(other.id, id) || other.id == id)&&(identical(other.hostId, hostId) || other.hostId == hostId)&&(identical(other.type, type) || other.type == type)&&(identical(other.bindPort, bindPort) || other.bindPort == bindPort)&&(identical(other.bindAddress, bindAddress) || other.bindAddress == bindAddress)&&(identical(other.destinationHost, destinationHost) || other.destinationHost == destinationHost)&&(identical(other.destinationPort, destinationPort) || other.destinationPort == destinationPort));
}


@override
int get hashCode => Object.hash(runtimeType,id,hostId,type,bindPort,bindAddress,destinationHost,destinationPort);

@override
String toString() {
  return 'PortForwardRule(id: $id, hostId: $hostId, type: $type, bindPort: $bindPort, bindAddress: $bindAddress, destinationHost: $destinationHost, destinationPort: $destinationPort)';
}


}

/// @nodoc
abstract mixin class $PortForwardRuleCopyWith<$Res>  {
  factory $PortForwardRuleCopyWith(PortForwardRule value, $Res Function(PortForwardRule) _then) = _$PortForwardRuleCopyWithImpl;
@useResult
$Res call({
 String id, String hostId, ForwardType type, Port bindPort, String bindAddress, Hostname? destinationHost, Port? destinationPort
});


$PortCopyWith<$Res> get bindPort;$HostnameCopyWith<$Res>? get destinationHost;$PortCopyWith<$Res>? get destinationPort;

}
/// @nodoc
class _$PortForwardRuleCopyWithImpl<$Res>
    implements $PortForwardRuleCopyWith<$Res> {
  _$PortForwardRuleCopyWithImpl(this._self, this._then);

  final PortForwardRule _self;
  final $Res Function(PortForwardRule) _then;

/// Create a copy of PortForwardRule
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? hostId = null,Object? type = null,Object? bindPort = null,Object? bindAddress = null,Object? destinationHost = freezed,Object? destinationPort = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,hostId: null == hostId ? _self.hostId : hostId // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as ForwardType,bindPort: null == bindPort ? _self.bindPort : bindPort // ignore: cast_nullable_to_non_nullable
as Port,bindAddress: null == bindAddress ? _self.bindAddress : bindAddress // ignore: cast_nullable_to_non_nullable
as String,destinationHost: freezed == destinationHost ? _self.destinationHost : destinationHost // ignore: cast_nullable_to_non_nullable
as Hostname?,destinationPort: freezed == destinationPort ? _self.destinationPort : destinationPort // ignore: cast_nullable_to_non_nullable
as Port?,
  ));
}
/// Create a copy of PortForwardRule
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PortCopyWith<$Res> get bindPort {
  
  return $PortCopyWith<$Res>(_self.bindPort, (value) {
    return _then(_self.copyWith(bindPort: value));
  });
}/// Create a copy of PortForwardRule
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HostnameCopyWith<$Res>? get destinationHost {
    if (_self.destinationHost == null) {
    return null;
  }

  return $HostnameCopyWith<$Res>(_self.destinationHost!, (value) {
    return _then(_self.copyWith(destinationHost: value));
  });
}/// Create a copy of PortForwardRule
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PortCopyWith<$Res>? get destinationPort {
    if (_self.destinationPort == null) {
    return null;
  }

  return $PortCopyWith<$Res>(_self.destinationPort!, (value) {
    return _then(_self.copyWith(destinationPort: value));
  });
}
}


/// Adds pattern-matching-related methods to [PortForwardRule].
extension PortForwardRulePatterns on PortForwardRule {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PortForwardRule value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PortForwardRule() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PortForwardRule value)  $default,){
final _that = this;
switch (_that) {
case _PortForwardRule():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PortForwardRule value)?  $default,){
final _that = this;
switch (_that) {
case _PortForwardRule() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String hostId,  ForwardType type,  Port bindPort,  String bindAddress,  Hostname? destinationHost,  Port? destinationPort)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PortForwardRule() when $default != null:
return $default(_that.id,_that.hostId,_that.type,_that.bindPort,_that.bindAddress,_that.destinationHost,_that.destinationPort);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String hostId,  ForwardType type,  Port bindPort,  String bindAddress,  Hostname? destinationHost,  Port? destinationPort)  $default,) {final _that = this;
switch (_that) {
case _PortForwardRule():
return $default(_that.id,_that.hostId,_that.type,_that.bindPort,_that.bindAddress,_that.destinationHost,_that.destinationPort);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String hostId,  ForwardType type,  Port bindPort,  String bindAddress,  Hostname? destinationHost,  Port? destinationPort)?  $default,) {final _that = this;
switch (_that) {
case _PortForwardRule() when $default != null:
return $default(_that.id,_that.hostId,_that.type,_that.bindPort,_that.bindAddress,_that.destinationHost,_that.destinationPort);case _:
  return null;

}
}

}

/// @nodoc


class _PortForwardRule implements PortForwardRule {
  const _PortForwardRule({required this.id, required this.hostId, required this.type, required this.bindPort, this.bindAddress = '127.0.0.1', this.destinationHost, this.destinationPort});
  

@override final  String id;
@override final  String hostId;
@override final  ForwardType type;
@override final  Port bindPort;
@override@JsonKey() final  String bindAddress;
@override final  Hostname? destinationHost;
@override final  Port? destinationPort;

/// Create a copy of PortForwardRule
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PortForwardRuleCopyWith<_PortForwardRule> get copyWith => __$PortForwardRuleCopyWithImpl<_PortForwardRule>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PortForwardRule&&(identical(other.id, id) || other.id == id)&&(identical(other.hostId, hostId) || other.hostId == hostId)&&(identical(other.type, type) || other.type == type)&&(identical(other.bindPort, bindPort) || other.bindPort == bindPort)&&(identical(other.bindAddress, bindAddress) || other.bindAddress == bindAddress)&&(identical(other.destinationHost, destinationHost) || other.destinationHost == destinationHost)&&(identical(other.destinationPort, destinationPort) || other.destinationPort == destinationPort));
}


@override
int get hashCode => Object.hash(runtimeType,id,hostId,type,bindPort,bindAddress,destinationHost,destinationPort);

@override
String toString() {
  return 'PortForwardRule(id: $id, hostId: $hostId, type: $type, bindPort: $bindPort, bindAddress: $bindAddress, destinationHost: $destinationHost, destinationPort: $destinationPort)';
}


}

/// @nodoc
abstract mixin class _$PortForwardRuleCopyWith<$Res> implements $PortForwardRuleCopyWith<$Res> {
  factory _$PortForwardRuleCopyWith(_PortForwardRule value, $Res Function(_PortForwardRule) _then) = __$PortForwardRuleCopyWithImpl;
@override @useResult
$Res call({
 String id, String hostId, ForwardType type, Port bindPort, String bindAddress, Hostname? destinationHost, Port? destinationPort
});


@override $PortCopyWith<$Res> get bindPort;@override $HostnameCopyWith<$Res>? get destinationHost;@override $PortCopyWith<$Res>? get destinationPort;

}
/// @nodoc
class __$PortForwardRuleCopyWithImpl<$Res>
    implements _$PortForwardRuleCopyWith<$Res> {
  __$PortForwardRuleCopyWithImpl(this._self, this._then);

  final _PortForwardRule _self;
  final $Res Function(_PortForwardRule) _then;

/// Create a copy of PortForwardRule
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? hostId = null,Object? type = null,Object? bindPort = null,Object? bindAddress = null,Object? destinationHost = freezed,Object? destinationPort = freezed,}) {
  return _then(_PortForwardRule(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,hostId: null == hostId ? _self.hostId : hostId // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as ForwardType,bindPort: null == bindPort ? _self.bindPort : bindPort // ignore: cast_nullable_to_non_nullable
as Port,bindAddress: null == bindAddress ? _self.bindAddress : bindAddress // ignore: cast_nullable_to_non_nullable
as String,destinationHost: freezed == destinationHost ? _self.destinationHost : destinationHost // ignore: cast_nullable_to_non_nullable
as Hostname?,destinationPort: freezed == destinationPort ? _self.destinationPort : destinationPort // ignore: cast_nullable_to_non_nullable
as Port?,
  ));
}

/// Create a copy of PortForwardRule
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PortCopyWith<$Res> get bindPort {
  
  return $PortCopyWith<$Res>(_self.bindPort, (value) {
    return _then(_self.copyWith(bindPort: value));
  });
}/// Create a copy of PortForwardRule
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HostnameCopyWith<$Res>? get destinationHost {
    if (_self.destinationHost == null) {
    return null;
  }

  return $HostnameCopyWith<$Res>(_self.destinationHost!, (value) {
    return _then(_self.copyWith(destinationHost: value));
  });
}/// Create a copy of PortForwardRule
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PortCopyWith<$Res>? get destinationPort {
    if (_self.destinationPort == null) {
    return null;
  }

  return $PortCopyWith<$Res>(_self.destinationPort!, (value) {
    return _then(_self.copyWith(destinationPort: value));
  });
}
}

// dart format on
