// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'hostname.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Hostname {

 String get value;
/// Create a copy of Hostname
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HostnameCopyWith<Hostname> get copyWith => _$HostnameCopyWithImpl<Hostname>(this as Hostname, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Hostname&&(identical(other.value, value) || other.value == value));
}


@override
int get hashCode => Object.hash(runtimeType,value);

@override
String toString() {
  return 'Hostname(value: $value)';
}


}

/// @nodoc
abstract mixin class $HostnameCopyWith<$Res>  {
  factory $HostnameCopyWith(Hostname value, $Res Function(Hostname) _then) = _$HostnameCopyWithImpl;
@useResult
$Res call({
 String value
});




}
/// @nodoc
class _$HostnameCopyWithImpl<$Res>
    implements $HostnameCopyWith<$Res> {
  _$HostnameCopyWithImpl(this._self, this._then);

  final Hostname _self;
  final $Res Function(Hostname) _then;

/// Create a copy of Hostname
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? value = null,}) {
  return _then(_self.copyWith(
value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc


class _Hostname implements Hostname {
  const _Hostname(this.value);
  

@override final  String value;

/// Create a copy of Hostname
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$HostnameCopyWith<_Hostname> get copyWith => __$HostnameCopyWithImpl<_Hostname>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Hostname&&(identical(other.value, value) || other.value == value));
}


@override
int get hashCode => Object.hash(runtimeType,value);

@override
String toString() {
  return 'Hostname._(value: $value)';
}


}

/// @nodoc
abstract mixin class _$HostnameCopyWith<$Res> implements $HostnameCopyWith<$Res> {
  factory _$HostnameCopyWith(_Hostname value, $Res Function(_Hostname) _then) = __$HostnameCopyWithImpl;
@override @useResult
$Res call({
 String value
});




}
/// @nodoc
class __$HostnameCopyWithImpl<$Res>
    implements _$HostnameCopyWith<$Res> {
  __$HostnameCopyWithImpl(this._self, this._then);

  final _Hostname _self;
  final $Res Function(_Hostname) _then;

/// Create a copy of Hostname
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? value = null,}) {
  return _then(_Hostname(
null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
