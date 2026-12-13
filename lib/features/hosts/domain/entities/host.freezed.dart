// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'host.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Host {

 String get id; String get alias; Hostname get address; Port get port; Protocol get protocol; String? get username; String? get identityId; String? get groupId; String? get jumpHostId;/// `socks5://` or `http://` URL the first connection goes through; see [parseProxy].
 String? get proxy; bool get agentForwarding;/// The SSH login only starts `mosh-server`; the session then runs over Mosh's UDP protocol.
 bool get mosh;/// Name of a terminal theme or font; null follows the app's terminal settings.
 String? get terminalTheme; String? get terminalFont;/// `latin1` for servers that still use ISO-8859-1; null is UTF-8.
 String? get encoding;/// Sent before the shell starts; servers only accept the names in their `AcceptEnv`.
 Map<String, String> get environment; String? get startupCommand; List<String> get tags;/// Seen at the last connection; see [systemFromInfo].
 String? get system;
/// Create a copy of Host
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HostCopyWith<Host> get copyWith => _$HostCopyWithImpl<Host>(this as Host, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Host&&(identical(other.id, id) || other.id == id)&&(identical(other.alias, alias) || other.alias == alias)&&(identical(other.address, address) || other.address == address)&&(identical(other.port, port) || other.port == port)&&(identical(other.protocol, protocol) || other.protocol == protocol)&&(identical(other.username, username) || other.username == username)&&(identical(other.identityId, identityId) || other.identityId == identityId)&&(identical(other.groupId, groupId) || other.groupId == groupId)&&(identical(other.jumpHostId, jumpHostId) || other.jumpHostId == jumpHostId)&&(identical(other.proxy, proxy) || other.proxy == proxy)&&(identical(other.agentForwarding, agentForwarding) || other.agentForwarding == agentForwarding)&&(identical(other.mosh, mosh) || other.mosh == mosh)&&(identical(other.terminalTheme, terminalTheme) || other.terminalTheme == terminalTheme)&&(identical(other.terminalFont, terminalFont) || other.terminalFont == terminalFont)&&(identical(other.encoding, encoding) || other.encoding == encoding)&&const DeepCollectionEquality().equals(other.environment, environment)&&(identical(other.startupCommand, startupCommand) || other.startupCommand == startupCommand)&&const DeepCollectionEquality().equals(other.tags, tags)&&(identical(other.system, system) || other.system == system));
}


@override
int get hashCode => Object.hashAll([runtimeType,id,alias,address,port,protocol,username,identityId,groupId,jumpHostId,proxy,agentForwarding,mosh,terminalTheme,terminalFont,encoding,const DeepCollectionEquality().hash(environment),startupCommand,const DeepCollectionEquality().hash(tags),system]);

@override
String toString() {
  return 'Host(id: $id, alias: $alias, address: $address, port: $port, protocol: $protocol, username: $username, identityId: $identityId, groupId: $groupId, jumpHostId: $jumpHostId, proxy: $proxy, agentForwarding: $agentForwarding, mosh: $mosh, terminalTheme: $terminalTheme, terminalFont: $terminalFont, encoding: $encoding, environment: $environment, startupCommand: $startupCommand, tags: $tags, system: $system)';
}


}

/// @nodoc
abstract mixin class $HostCopyWith<$Res>  {
  factory $HostCopyWith(Host value, $Res Function(Host) _then) = _$HostCopyWithImpl;
@useResult
$Res call({
 String id, String alias, Hostname address, Port port, Protocol protocol, String? username, String? identityId, String? groupId, String? jumpHostId, String? proxy, bool agentForwarding, bool mosh, String? terminalTheme, String? terminalFont, String? encoding, Map<String, String> environment, String? startupCommand, List<String> tags, String? system
});


$HostnameCopyWith<$Res> get address;$PortCopyWith<$Res> get port;

}
/// @nodoc
class _$HostCopyWithImpl<$Res>
    implements $HostCopyWith<$Res> {
  _$HostCopyWithImpl(this._self, this._then);

  final Host _self;
  final $Res Function(Host) _then;

/// Create a copy of Host
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? alias = null,Object? address = null,Object? port = null,Object? protocol = null,Object? username = freezed,Object? identityId = freezed,Object? groupId = freezed,Object? jumpHostId = freezed,Object? proxy = freezed,Object? agentForwarding = null,Object? mosh = null,Object? terminalTheme = freezed,Object? terminalFont = freezed,Object? encoding = freezed,Object? environment = null,Object? startupCommand = freezed,Object? tags = null,Object? system = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,alias: null == alias ? _self.alias : alias // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as Hostname,port: null == port ? _self.port : port // ignore: cast_nullable_to_non_nullable
as Port,protocol: null == protocol ? _self.protocol : protocol // ignore: cast_nullable_to_non_nullable
as Protocol,username: freezed == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String?,identityId: freezed == identityId ? _self.identityId : identityId // ignore: cast_nullable_to_non_nullable
as String?,groupId: freezed == groupId ? _self.groupId : groupId // ignore: cast_nullable_to_non_nullable
as String?,jumpHostId: freezed == jumpHostId ? _self.jumpHostId : jumpHostId // ignore: cast_nullable_to_non_nullable
as String?,proxy: freezed == proxy ? _self.proxy : proxy // ignore: cast_nullable_to_non_nullable
as String?,agentForwarding: null == agentForwarding ? _self.agentForwarding : agentForwarding // ignore: cast_nullable_to_non_nullable
as bool,mosh: null == mosh ? _self.mosh : mosh // ignore: cast_nullable_to_non_nullable
as bool,terminalTheme: freezed == terminalTheme ? _self.terminalTheme : terminalTheme // ignore: cast_nullable_to_non_nullable
as String?,terminalFont: freezed == terminalFont ? _self.terminalFont : terminalFont // ignore: cast_nullable_to_non_nullable
as String?,encoding: freezed == encoding ? _self.encoding : encoding // ignore: cast_nullable_to_non_nullable
as String?,environment: null == environment ? _self.environment : environment // ignore: cast_nullable_to_non_nullable
as Map<String, String>,startupCommand: freezed == startupCommand ? _self.startupCommand : startupCommand // ignore: cast_nullable_to_non_nullable
as String?,tags: null == tags ? _self.tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>,system: freezed == system ? _self.system : system // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of Host
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HostnameCopyWith<$Res> get address {
  
  return $HostnameCopyWith<$Res>(_self.address, (value) {
    return _then(_self.copyWith(address: value));
  });
}/// Create a copy of Host
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PortCopyWith<$Res> get port {
  
  return $PortCopyWith<$Res>(_self.port, (value) {
    return _then(_self.copyWith(port: value));
  });
}
}


/// Adds pattern-matching-related methods to [Host].
extension HostPatterns on Host {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Host value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Host() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Host value)  $default,){
final _that = this;
switch (_that) {
case _Host():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Host value)?  $default,){
final _that = this;
switch (_that) {
case _Host() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String alias,  Hostname address,  Port port,  Protocol protocol,  String? username,  String? identityId,  String? groupId,  String? jumpHostId,  String? proxy,  bool agentForwarding,  bool mosh,  String? terminalTheme,  String? terminalFont,  String? encoding,  Map<String, String> environment,  String? startupCommand,  List<String> tags,  String? system)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Host() when $default != null:
return $default(_that.id,_that.alias,_that.address,_that.port,_that.protocol,_that.username,_that.identityId,_that.groupId,_that.jumpHostId,_that.proxy,_that.agentForwarding,_that.mosh,_that.terminalTheme,_that.terminalFont,_that.encoding,_that.environment,_that.startupCommand,_that.tags,_that.system);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String alias,  Hostname address,  Port port,  Protocol protocol,  String? username,  String? identityId,  String? groupId,  String? jumpHostId,  String? proxy,  bool agentForwarding,  bool mosh,  String? terminalTheme,  String? terminalFont,  String? encoding,  Map<String, String> environment,  String? startupCommand,  List<String> tags,  String? system)  $default,) {final _that = this;
switch (_that) {
case _Host():
return $default(_that.id,_that.alias,_that.address,_that.port,_that.protocol,_that.username,_that.identityId,_that.groupId,_that.jumpHostId,_that.proxy,_that.agentForwarding,_that.mosh,_that.terminalTheme,_that.terminalFont,_that.encoding,_that.environment,_that.startupCommand,_that.tags,_that.system);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String alias,  Hostname address,  Port port,  Protocol protocol,  String? username,  String? identityId,  String? groupId,  String? jumpHostId,  String? proxy,  bool agentForwarding,  bool mosh,  String? terminalTheme,  String? terminalFont,  String? encoding,  Map<String, String> environment,  String? startupCommand,  List<String> tags,  String? system)?  $default,) {final _that = this;
switch (_that) {
case _Host() when $default != null:
return $default(_that.id,_that.alias,_that.address,_that.port,_that.protocol,_that.username,_that.identityId,_that.groupId,_that.jumpHostId,_that.proxy,_that.agentForwarding,_that.mosh,_that.terminalTheme,_that.terminalFont,_that.encoding,_that.environment,_that.startupCommand,_that.tags,_that.system);case _:
  return null;

}
}

}

/// @nodoc


class _Host implements Host {
  const _Host({required this.id, required this.alias, required this.address, this.port = Port.ssh, this.protocol = Protocol.ssh, this.username, this.identityId, this.groupId, this.jumpHostId, this.proxy, this.agentForwarding = false, this.mosh = false, this.terminalTheme, this.terminalFont, this.encoding, final  Map<String, String> environment = const <String, String>{}, this.startupCommand, final  List<String> tags = const <String>[], this.system}): _environment = environment,_tags = tags;
  

@override final  String id;
@override final  String alias;
@override final  Hostname address;
@override@JsonKey() final  Port port;
@override@JsonKey() final  Protocol protocol;
@override final  String? username;
@override final  String? identityId;
@override final  String? groupId;
@override final  String? jumpHostId;
/// `socks5://` or `http://` URL the first connection goes through; see [parseProxy].
@override final  String? proxy;
@override@JsonKey() final  bool agentForwarding;
/// The SSH login only starts `mosh-server`; the session then runs over Mosh's UDP protocol.
@override@JsonKey() final  bool mosh;
/// Name of a terminal theme or font; null follows the app's terminal settings.
@override final  String? terminalTheme;
@override final  String? terminalFont;
/// `latin1` for servers that still use ISO-8859-1; null is UTF-8.
@override final  String? encoding;
/// Sent before the shell starts; servers only accept the names in their `AcceptEnv`.
 final  Map<String, String> _environment;
/// Sent before the shell starts; servers only accept the names in their `AcceptEnv`.
@override@JsonKey() Map<String, String> get environment {
  if (_environment is EqualUnmodifiableMapView) return _environment;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_environment);
}

@override final  String? startupCommand;
 final  List<String> _tags;
@override@JsonKey() List<String> get tags {
  if (_tags is EqualUnmodifiableListView) return _tags;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_tags);
}

/// Seen at the last connection; see [systemFromInfo].
@override final  String? system;

/// Create a copy of Host
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HostCopyWith<_Host> get copyWith => __$HostCopyWithImpl<_Host>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Host&&(identical(other.id, id) || other.id == id)&&(identical(other.alias, alias) || other.alias == alias)&&(identical(other.address, address) || other.address == address)&&(identical(other.port, port) || other.port == port)&&(identical(other.protocol, protocol) || other.protocol == protocol)&&(identical(other.username, username) || other.username == username)&&(identical(other.identityId, identityId) || other.identityId == identityId)&&(identical(other.groupId, groupId) || other.groupId == groupId)&&(identical(other.jumpHostId, jumpHostId) || other.jumpHostId == jumpHostId)&&(identical(other.proxy, proxy) || other.proxy == proxy)&&(identical(other.agentForwarding, agentForwarding) || other.agentForwarding == agentForwarding)&&(identical(other.mosh, mosh) || other.mosh == mosh)&&(identical(other.terminalTheme, terminalTheme) || other.terminalTheme == terminalTheme)&&(identical(other.terminalFont, terminalFont) || other.terminalFont == terminalFont)&&(identical(other.encoding, encoding) || other.encoding == encoding)&&const DeepCollectionEquality().equals(other._environment, _environment)&&(identical(other.startupCommand, startupCommand) || other.startupCommand == startupCommand)&&const DeepCollectionEquality().equals(other._tags, _tags)&&(identical(other.system, system) || other.system == system));
}


@override
int get hashCode => Object.hashAll([runtimeType,id,alias,address,port,protocol,username,identityId,groupId,jumpHostId,proxy,agentForwarding,mosh,terminalTheme,terminalFont,encoding,const DeepCollectionEquality().hash(_environment),startupCommand,const DeepCollectionEquality().hash(_tags),system]);

@override
String toString() {
  return 'Host(id: $id, alias: $alias, address: $address, port: $port, protocol: $protocol, username: $username, identityId: $identityId, groupId: $groupId, jumpHostId: $jumpHostId, proxy: $proxy, agentForwarding: $agentForwarding, mosh: $mosh, terminalTheme: $terminalTheme, terminalFont: $terminalFont, encoding: $encoding, environment: $environment, startupCommand: $startupCommand, tags: $tags, system: $system)';
}


}

/// @nodoc
abstract mixin class _$HostCopyWith<$Res> implements $HostCopyWith<$Res> {
  factory _$HostCopyWith(_Host value, $Res Function(_Host) _then) = __$HostCopyWithImpl;
@override @useResult
$Res call({
 String id, String alias, Hostname address, Port port, Protocol protocol, String? username, String? identityId, String? groupId, String? jumpHostId, String? proxy, bool agentForwarding, bool mosh, String? terminalTheme, String? terminalFont, String? encoding, Map<String, String> environment, String? startupCommand, List<String> tags, String? system
});


@override $HostnameCopyWith<$Res> get address;@override $PortCopyWith<$Res> get port;

}
/// @nodoc
class __$HostCopyWithImpl<$Res>
    implements _$HostCopyWith<$Res> {
  __$HostCopyWithImpl(this._self, this._then);

  final _Host _self;
  final $Res Function(_Host) _then;

/// Create a copy of Host
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? alias = null,Object? address = null,Object? port = null,Object? protocol = null,Object? username = freezed,Object? identityId = freezed,Object? groupId = freezed,Object? jumpHostId = freezed,Object? proxy = freezed,Object? agentForwarding = null,Object? mosh = null,Object? terminalTheme = freezed,Object? terminalFont = freezed,Object? encoding = freezed,Object? environment = null,Object? startupCommand = freezed,Object? tags = null,Object? system = freezed,}) {
  return _then(_Host(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,alias: null == alias ? _self.alias : alias // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as Hostname,port: null == port ? _self.port : port // ignore: cast_nullable_to_non_nullable
as Port,protocol: null == protocol ? _self.protocol : protocol // ignore: cast_nullable_to_non_nullable
as Protocol,username: freezed == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String?,identityId: freezed == identityId ? _self.identityId : identityId // ignore: cast_nullable_to_non_nullable
as String?,groupId: freezed == groupId ? _self.groupId : groupId // ignore: cast_nullable_to_non_nullable
as String?,jumpHostId: freezed == jumpHostId ? _self.jumpHostId : jumpHostId // ignore: cast_nullable_to_non_nullable
as String?,proxy: freezed == proxy ? _self.proxy : proxy // ignore: cast_nullable_to_non_nullable
as String?,agentForwarding: null == agentForwarding ? _self.agentForwarding : agentForwarding // ignore: cast_nullable_to_non_nullable
as bool,mosh: null == mosh ? _self.mosh : mosh // ignore: cast_nullable_to_non_nullable
as bool,terminalTheme: freezed == terminalTheme ? _self.terminalTheme : terminalTheme // ignore: cast_nullable_to_non_nullable
as String?,terminalFont: freezed == terminalFont ? _self.terminalFont : terminalFont // ignore: cast_nullable_to_non_nullable
as String?,encoding: freezed == encoding ? _self.encoding : encoding // ignore: cast_nullable_to_non_nullable
as String?,environment: null == environment ? _self._environment : environment // ignore: cast_nullable_to_non_nullable
as Map<String, String>,startupCommand: freezed == startupCommand ? _self.startupCommand : startupCommand // ignore: cast_nullable_to_non_nullable
as String?,tags: null == tags ? _self._tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>,system: freezed == system ? _self.system : system // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of Host
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$HostnameCopyWith<$Res> get address {
  
  return $HostnameCopyWith<$Res>(_self.address, (value) {
    return _then(_self.copyWith(address: value));
  });
}/// Create a copy of Host
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PortCopyWith<$Res> get port {
  
  return $PortCopyWith<$Res>(_self.port, (value) {
    return _then(_self.copyWith(port: value));
  });
}
}

// dart format on
