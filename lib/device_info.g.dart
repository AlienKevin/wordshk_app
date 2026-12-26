// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_info.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AndroidInfo _$AndroidInfoFromJson(Map<String, dynamic> json) => AndroidInfo(
  json['release'] as String,
  (json['sdkInt'] as num).toInt(),
  json['manufacturer'] as String,
  json['model'] as String,
  $type: json['runtimeType'] as String?,
);

Map<String, dynamic> _$AndroidInfoToJson(AndroidInfo instance) =>
    <String, dynamic>{
      'release': instance.release,
      'sdkInt': instance.sdkInt,
      'manufacturer': instance.manufacturer,
      'model': instance.model,
      'runtimeType': instance.$type,
    };

IosInfo _$IosInfoFromJson(Map<String, dynamic> json) => IosInfo(
  json['systemName'] as String,
  json['version'] as String,
  $type: json['runtimeType'] as String?,
);

Map<String, dynamic> _$IosInfoToJson(IosInfo instance) => <String, dynamic>{
  'systemName': instance.systemName,
  'version': instance.version,
  'runtimeType': instance.$type,
};

OtherInfo _$OtherInfoFromJson(Map<String, dynamic> json) =>
    OtherInfo($type: json['runtimeType'] as String?);

Map<String, dynamic> _$OtherInfoToJson(OtherInfo instance) => <String, dynamic>{
  'runtimeType': instance.$type,
};
