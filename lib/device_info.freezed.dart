// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'device_info.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
DeviceInfo _$DeviceInfoFromJson(
  Map<String, dynamic> json
) {
        switch (json['runtimeType']) {
                  case 'android':
          return AndroidInfo.fromJson(
            json
          );
                case 'ios':
          return IosInfo.fromJson(
            json
          );
                case 'other':
          return OtherInfo.fromJson(
            json
          );

          default:
            throw CheckedFromJsonException(
  json,
  'runtimeType',
  'DeviceInfo',
  'Invalid union type "${json['runtimeType']}"!'
);
        }

}

/// @nodoc
mixin _$DeviceInfo {



  /// Serializes this DeviceInfo to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is DeviceInfo);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'DeviceInfo()';
}


}

/// @nodoc
class $DeviceInfoCopyWith<$Res>  {
$DeviceInfoCopyWith(DeviceInfo _, $Res Function(DeviceInfo) __);
}


/// Adds pattern-matching-related methods to [DeviceInfo].
extension DeviceInfoPatterns on DeviceInfo {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( AndroidInfo value)?  android,TResult Function( IosInfo value)?  ios,TResult Function( OtherInfo value)?  other,required TResult orElse(),}){
final _that = this;
switch (_that) {
case AndroidInfo() when android != null:
return android(_that);case IosInfo() when ios != null:
return ios(_that);case OtherInfo() when other != null:
return other(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( AndroidInfo value)  android,required TResult Function( IosInfo value)  ios,required TResult Function( OtherInfo value)  other,}){
final _that = this;
switch (_that) {
case AndroidInfo():
return android(_that);case IosInfo():
return ios(_that);case OtherInfo():
return other(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( AndroidInfo value)?  android,TResult? Function( IosInfo value)?  ios,TResult? Function( OtherInfo value)?  other,}){
final _that = this;
switch (_that) {
case AndroidInfo() when android != null:
return android(_that);case IosInfo() when ios != null:
return ios(_that);case OtherInfo() when other != null:
return other(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( String release,  int sdkInt,  String manufacturer,  String model)?  android,TResult Function( String systemName,  String version)?  ios,TResult Function()?  other,required TResult orElse(),}) {final _that = this;
switch (_that) {
case AndroidInfo() when android != null:
return android(_that.release,_that.sdkInt,_that.manufacturer,_that.model);case IosInfo() when ios != null:
return ios(_that.systemName,_that.version);case OtherInfo() when other != null:
return other();case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( String release,  int sdkInt,  String manufacturer,  String model)  android,required TResult Function( String systemName,  String version)  ios,required TResult Function()  other,}) {final _that = this;
switch (_that) {
case AndroidInfo():
return android(_that.release,_that.sdkInt,_that.manufacturer,_that.model);case IosInfo():
return ios(_that.systemName,_that.version);case OtherInfo():
return other();}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( String release,  int sdkInt,  String manufacturer,  String model)?  android,TResult? Function( String systemName,  String version)?  ios,TResult? Function()?  other,}) {final _that = this;
switch (_that) {
case AndroidInfo() when android != null:
return android(_that.release,_that.sdkInt,_that.manufacturer,_that.model);case IosInfo() when ios != null:
return ios(_that.systemName,_that.version);case OtherInfo() when other != null:
return other();case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class AndroidInfo implements DeviceInfo {
  const AndroidInfo(this.release, this.sdkInt, this.manufacturer, this.model, { String? $type}): $type = $type ?? 'android';
  factory AndroidInfo.fromJson(Map<String, dynamic> json) => _$AndroidInfoFromJson(json);

 final  String release;
 final  int sdkInt;
 final  String manufacturer;
 final  String model;

@JsonKey(name: 'runtimeType')
final String $type;


/// Create a copy of DeviceInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AndroidInfoCopyWith<AndroidInfo> get copyWith => _$AndroidInfoCopyWithImpl<AndroidInfo>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AndroidInfoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AndroidInfo&&(identical(other.release, release) || other.release == release)&&(identical(other.sdkInt, sdkInt) || other.sdkInt == sdkInt)&&(identical(other.manufacturer, manufacturer) || other.manufacturer == manufacturer)&&(identical(other.model, model) || other.model == model));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,release,sdkInt,manufacturer,model);
}

@override
String toString() {
    return 'DeviceInfo.android(release: $release, sdkInt: $sdkInt, manufacturer: $manufacturer, model: $model)';
}


}

/// @nodoc
abstract mixin class $AndroidInfoCopyWith<$Res> implements $DeviceInfoCopyWith<$Res> {
  factory $AndroidInfoCopyWith(AndroidInfo value, $Res Function(AndroidInfo) _then) = _$AndroidInfoCopyWithImpl;
@useResult
$Res call({
 String release, int sdkInt, String manufacturer, String model
});




}
/// @nodoc
class _$AndroidInfoCopyWithImpl<$Res>
    implements $AndroidInfoCopyWith<$Res> {
  _$AndroidInfoCopyWithImpl(this._self, this._then);

  final AndroidInfo _self;
  final $Res Function(AndroidInfo) _then;

/// Create a copy of DeviceInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? release = null,Object? sdkInt = null,Object? manufacturer = null,Object? model = null,}) {
  return _then(AndroidInfo(
null == release ? _self.release : release // ignore: cast_nullable_to_non_nullable
as String,null == sdkInt ? _self.sdkInt : sdkInt // ignore: cast_nullable_to_non_nullable
as int,null == manufacturer ? _self.manufacturer : manufacturer // ignore: cast_nullable_to_non_nullable
as String,null == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class IosInfo implements DeviceInfo {
  const IosInfo(this.systemName, this.version, { String? $type}): $type = $type ?? 'ios';
  factory IosInfo.fromJson(Map<String, dynamic> json) => _$IosInfoFromJson(json);

 final  String systemName;
 final  String version;

@JsonKey(name: 'runtimeType')
final String $type;


/// Create a copy of DeviceInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$IosInfoCopyWith<IosInfo> get copyWith => _$IosInfoCopyWithImpl<IosInfo>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$IosInfoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is IosInfo&&(identical(other.systemName, systemName) || other.systemName == systemName)&&(identical(other.version, version) || other.version == version));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,systemName,version);
}

@override
String toString() {
    return 'DeviceInfo.ios(systemName: $systemName, version: $version)';
}


}

/// @nodoc
abstract mixin class $IosInfoCopyWith<$Res> implements $DeviceInfoCopyWith<$Res> {
  factory $IosInfoCopyWith(IosInfo value, $Res Function(IosInfo) _then) = _$IosInfoCopyWithImpl;
@useResult
$Res call({
 String systemName, String version
});




}
/// @nodoc
class _$IosInfoCopyWithImpl<$Res>
    implements $IosInfoCopyWith<$Res> {
  _$IosInfoCopyWithImpl(this._self, this._then);

  final IosInfo _self;
  final $Res Function(IosInfo) _then;

/// Create a copy of DeviceInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? systemName = null,Object? version = null,}) {
  return _then(IosInfo(
null == systemName ? _self.systemName : systemName // ignore: cast_nullable_to_non_nullable
as String,null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class OtherInfo implements DeviceInfo {
  const OtherInfo({ String? $type}): $type = $type ?? 'other';
  factory OtherInfo.fromJson(Map<String, dynamic> json) => _$OtherInfoFromJson(json);



@JsonKey(name: 'runtimeType')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$OtherInfoToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is OtherInfo);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'DeviceInfo.other()';
}


}




// dart format on
