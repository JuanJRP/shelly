// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'file_browser_view_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$FileBrowserState {

 String get title; bool get connecting; String? get error; String? get remotePath; List<RemoteEntry> get remoteEntries; LocalFolder? get folder;/// From the picked folder (id null) down to the directory shown.
 List<LocalDirectory> get localPath; List<LocalEntry> get localEntries;/// What is being copied right now, shown under the lists.
 String? get transfer; String? get home; FileSort get sort; bool get showHidden;/// Filters the folder shown; empty shows everything.
 String get query;
/// Create a copy of FileBrowserState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FileBrowserStateCopyWith<FileBrowserState> get copyWith => _$FileBrowserStateCopyWithImpl<FileBrowserState>(this as FileBrowserState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FileBrowserState&&(identical(other.title, title) || other.title == title)&&(identical(other.connecting, connecting) || other.connecting == connecting)&&(identical(other.error, error) || other.error == error)&&(identical(other.remotePath, remotePath) || other.remotePath == remotePath)&&const DeepCollectionEquality().equals(other.remoteEntries, remoteEntries)&&(identical(other.folder, folder) || other.folder == folder)&&const DeepCollectionEquality().equals(other.localPath, localPath)&&const DeepCollectionEquality().equals(other.localEntries, localEntries)&&(identical(other.transfer, transfer) || other.transfer == transfer)&&(identical(other.home, home) || other.home == home)&&(identical(other.sort, sort) || other.sort == sort)&&(identical(other.showHidden, showHidden) || other.showHidden == showHidden)&&(identical(other.query, query) || other.query == query));
}


@override
int get hashCode => Object.hash(runtimeType,title,connecting,error,remotePath,const DeepCollectionEquality().hash(remoteEntries),folder,const DeepCollectionEquality().hash(localPath),const DeepCollectionEquality().hash(localEntries),transfer,home,sort,showHidden,query);

@override
String toString() {
  return 'FileBrowserState(title: $title, connecting: $connecting, error: $error, remotePath: $remotePath, remoteEntries: $remoteEntries, folder: $folder, localPath: $localPath, localEntries: $localEntries, transfer: $transfer, home: $home, sort: $sort, showHidden: $showHidden, query: $query)';
}


}

/// @nodoc
abstract mixin class $FileBrowserStateCopyWith<$Res>  {
  factory $FileBrowserStateCopyWith(FileBrowserState value, $Res Function(FileBrowserState) _then) = _$FileBrowserStateCopyWithImpl;
@useResult
$Res call({
 String title, bool connecting, String? error, String? remotePath, List<RemoteEntry> remoteEntries, LocalFolder? folder, List<LocalDirectory> localPath, List<LocalEntry> localEntries, String? transfer, String? home, FileSort sort, bool showHidden, String query
});




}
/// @nodoc
class _$FileBrowserStateCopyWithImpl<$Res>
    implements $FileBrowserStateCopyWith<$Res> {
  _$FileBrowserStateCopyWithImpl(this._self, this._then);

  final FileBrowserState _self;
  final $Res Function(FileBrowserState) _then;

/// Create a copy of FileBrowserState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? title = null,Object? connecting = null,Object? error = freezed,Object? remotePath = freezed,Object? remoteEntries = null,Object? folder = freezed,Object? localPath = null,Object? localEntries = null,Object? transfer = freezed,Object? home = freezed,Object? sort = null,Object? showHidden = null,Object? query = null,}) {
  return _then(_self.copyWith(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,connecting: null == connecting ? _self.connecting : connecting // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,remotePath: freezed == remotePath ? _self.remotePath : remotePath // ignore: cast_nullable_to_non_nullable
as String?,remoteEntries: null == remoteEntries ? _self.remoteEntries : remoteEntries // ignore: cast_nullable_to_non_nullable
as List<RemoteEntry>,folder: freezed == folder ? _self.folder : folder // ignore: cast_nullable_to_non_nullable
as LocalFolder?,localPath: null == localPath ? _self.localPath : localPath // ignore: cast_nullable_to_non_nullable
as List<LocalDirectory>,localEntries: null == localEntries ? _self.localEntries : localEntries // ignore: cast_nullable_to_non_nullable
as List<LocalEntry>,transfer: freezed == transfer ? _self.transfer : transfer // ignore: cast_nullable_to_non_nullable
as String?,home: freezed == home ? _self.home : home // ignore: cast_nullable_to_non_nullable
as String?,sort: null == sort ? _self.sort : sort // ignore: cast_nullable_to_non_nullable
as FileSort,showHidden: null == showHidden ? _self.showHidden : showHidden // ignore: cast_nullable_to_non_nullable
as bool,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [FileBrowserState].
extension FileBrowserStatePatterns on FileBrowserState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FileBrowserState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FileBrowserState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FileBrowserState value)  $default,){
final _that = this;
switch (_that) {
case _FileBrowserState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FileBrowserState value)?  $default,){
final _that = this;
switch (_that) {
case _FileBrowserState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String title,  bool connecting,  String? error,  String? remotePath,  List<RemoteEntry> remoteEntries,  LocalFolder? folder,  List<LocalDirectory> localPath,  List<LocalEntry> localEntries,  String? transfer,  String? home,  FileSort sort,  bool showHidden,  String query)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FileBrowserState() when $default != null:
return $default(_that.title,_that.connecting,_that.error,_that.remotePath,_that.remoteEntries,_that.folder,_that.localPath,_that.localEntries,_that.transfer,_that.home,_that.sort,_that.showHidden,_that.query);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String title,  bool connecting,  String? error,  String? remotePath,  List<RemoteEntry> remoteEntries,  LocalFolder? folder,  List<LocalDirectory> localPath,  List<LocalEntry> localEntries,  String? transfer,  String? home,  FileSort sort,  bool showHidden,  String query)  $default,) {final _that = this;
switch (_that) {
case _FileBrowserState():
return $default(_that.title,_that.connecting,_that.error,_that.remotePath,_that.remoteEntries,_that.folder,_that.localPath,_that.localEntries,_that.transfer,_that.home,_that.sort,_that.showHidden,_that.query);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String title,  bool connecting,  String? error,  String? remotePath,  List<RemoteEntry> remoteEntries,  LocalFolder? folder,  List<LocalDirectory> localPath,  List<LocalEntry> localEntries,  String? transfer,  String? home,  FileSort sort,  bool showHidden,  String query)?  $default,) {final _that = this;
switch (_that) {
case _FileBrowserState() when $default != null:
return $default(_that.title,_that.connecting,_that.error,_that.remotePath,_that.remoteEntries,_that.folder,_that.localPath,_that.localEntries,_that.transfer,_that.home,_that.sort,_that.showHidden,_that.query);case _:
  return null;

}
}

}

/// @nodoc


class _FileBrowserState implements FileBrowserState {
  const _FileBrowserState({this.title = '', this.connecting = true, this.error, this.remotePath, final  List<RemoteEntry> remoteEntries = const <RemoteEntry>[], this.folder, final  List<LocalDirectory> localPath = const <LocalDirectory>[], final  List<LocalEntry> localEntries = const <LocalEntry>[], this.transfer, this.home, this.sort = FileSort.name, this.showHidden = false, this.query = ''}): _remoteEntries = remoteEntries,_localPath = localPath,_localEntries = localEntries;
  

@override@JsonKey() final  String title;
@override@JsonKey() final  bool connecting;
@override final  String? error;
@override final  String? remotePath;
 final  List<RemoteEntry> _remoteEntries;
@override@JsonKey() List<RemoteEntry> get remoteEntries {
  if (_remoteEntries is EqualUnmodifiableListView) return _remoteEntries;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_remoteEntries);
}

@override final  LocalFolder? folder;
/// From the picked folder (id null) down to the directory shown.
 final  List<LocalDirectory> _localPath;
/// From the picked folder (id null) down to the directory shown.
@override@JsonKey() List<LocalDirectory> get localPath {
  if (_localPath is EqualUnmodifiableListView) return _localPath;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_localPath);
}

 final  List<LocalEntry> _localEntries;
@override@JsonKey() List<LocalEntry> get localEntries {
  if (_localEntries is EqualUnmodifiableListView) return _localEntries;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_localEntries);
}

/// What is being copied right now, shown under the lists.
@override final  String? transfer;
@override final  String? home;
@override@JsonKey() final  FileSort sort;
@override@JsonKey() final  bool showHidden;
/// Filters the folder shown; empty shows everything.
@override@JsonKey() final  String query;

/// Create a copy of FileBrowserState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FileBrowserStateCopyWith<_FileBrowserState> get copyWith => __$FileBrowserStateCopyWithImpl<_FileBrowserState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _FileBrowserState&&(identical(other.title, title) || other.title == title)&&(identical(other.connecting, connecting) || other.connecting == connecting)&&(identical(other.error, error) || other.error == error)&&(identical(other.remotePath, remotePath) || other.remotePath == remotePath)&&const DeepCollectionEquality().equals(other._remoteEntries, _remoteEntries)&&(identical(other.folder, folder) || other.folder == folder)&&const DeepCollectionEquality().equals(other._localPath, _localPath)&&const DeepCollectionEquality().equals(other._localEntries, _localEntries)&&(identical(other.transfer, transfer) || other.transfer == transfer)&&(identical(other.home, home) || other.home == home)&&(identical(other.sort, sort) || other.sort == sort)&&(identical(other.showHidden, showHidden) || other.showHidden == showHidden)&&(identical(other.query, query) || other.query == query));
}


@override
int get hashCode => Object.hash(runtimeType,title,connecting,error,remotePath,const DeepCollectionEquality().hash(_remoteEntries),folder,const DeepCollectionEquality().hash(_localPath),const DeepCollectionEquality().hash(_localEntries),transfer,home,sort,showHidden,query);

@override
String toString() {
  return 'FileBrowserState(title: $title, connecting: $connecting, error: $error, remotePath: $remotePath, remoteEntries: $remoteEntries, folder: $folder, localPath: $localPath, localEntries: $localEntries, transfer: $transfer, home: $home, sort: $sort, showHidden: $showHidden, query: $query)';
}


}

/// @nodoc
abstract mixin class _$FileBrowserStateCopyWith<$Res> implements $FileBrowserStateCopyWith<$Res> {
  factory _$FileBrowserStateCopyWith(_FileBrowserState value, $Res Function(_FileBrowserState) _then) = __$FileBrowserStateCopyWithImpl;
@override @useResult
$Res call({
 String title, bool connecting, String? error, String? remotePath, List<RemoteEntry> remoteEntries, LocalFolder? folder, List<LocalDirectory> localPath, List<LocalEntry> localEntries, String? transfer, String? home, FileSort sort, bool showHidden, String query
});




}
/// @nodoc
class __$FileBrowserStateCopyWithImpl<$Res>
    implements _$FileBrowserStateCopyWith<$Res> {
  __$FileBrowserStateCopyWithImpl(this._self, this._then);

  final _FileBrowserState _self;
  final $Res Function(_FileBrowserState) _then;

/// Create a copy of FileBrowserState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? title = null,Object? connecting = null,Object? error = freezed,Object? remotePath = freezed,Object? remoteEntries = null,Object? folder = freezed,Object? localPath = null,Object? localEntries = null,Object? transfer = freezed,Object? home = freezed,Object? sort = null,Object? showHidden = null,Object? query = null,}) {
  return _then(_FileBrowserState(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,connecting: null == connecting ? _self.connecting : connecting // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,remotePath: freezed == remotePath ? _self.remotePath : remotePath // ignore: cast_nullable_to_non_nullable
as String?,remoteEntries: null == remoteEntries ? _self._remoteEntries : remoteEntries // ignore: cast_nullable_to_non_nullable
as List<RemoteEntry>,folder: freezed == folder ? _self.folder : folder // ignore: cast_nullable_to_non_nullable
as LocalFolder?,localPath: null == localPath ? _self._localPath : localPath // ignore: cast_nullable_to_non_nullable
as List<LocalDirectory>,localEntries: null == localEntries ? _self._localEntries : localEntries // ignore: cast_nullable_to_non_nullable
as List<LocalEntry>,transfer: freezed == transfer ? _self.transfer : transfer // ignore: cast_nullable_to_non_nullable
as String?,home: freezed == home ? _self.home : home // ignore: cast_nullable_to_non_nullable
as String?,sort: null == sort ? _self.sort : sort // ignore: cast_nullable_to_non_nullable
as FileSort,showHidden: null == showHidden ? _self.showHidden : showHidden // ignore: cast_nullable_to_non_nullable
as bool,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
