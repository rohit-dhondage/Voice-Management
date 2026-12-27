// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ApiUserProfile {

 String get id; String get uniqueId; String get fullName; String? get email; String get mobileNumber; String get role; bool get isIm; bool get isCentreHead; bool get onBreak; bool get dailySadhanaReminderEnabled; CentreSummary? get centre; GroupSummary? get group; CounsellorSummary? get counsellor; String get residenceStatus; String get accountStatus; String? get rejectionReason; String? get profilePhotoUrl; DateTime get createdAt;
/// Create a copy of ApiUserProfile
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ApiUserProfileCopyWith<ApiUserProfile> get copyWith => _$ApiUserProfileCopyWithImpl<ApiUserProfile>(this as ApiUserProfile, _$identity);

  /// Serializes this ApiUserProfile to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ApiUserProfile&&(identical(other.id, id) || other.id == id)&&(identical(other.uniqueId, uniqueId) || other.uniqueId == uniqueId)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.email, email) || other.email == email)&&(identical(other.mobileNumber, mobileNumber) || other.mobileNumber == mobileNumber)&&(identical(other.role, role) || other.role == role)&&(identical(other.isIm, isIm) || other.isIm == isIm)&&(identical(other.isCentreHead, isCentreHead) || other.isCentreHead == isCentreHead)&&(identical(other.onBreak, onBreak) || other.onBreak == onBreak)&&(identical(other.dailySadhanaReminderEnabled, dailySadhanaReminderEnabled) || other.dailySadhanaReminderEnabled == dailySadhanaReminderEnabled)&&(identical(other.centre, centre) || other.centre == centre)&&(identical(other.group, group) || other.group == group)&&(identical(other.counsellor, counsellor) || other.counsellor == counsellor)&&(identical(other.residenceStatus, residenceStatus) || other.residenceStatus == residenceStatus)&&(identical(other.accountStatus, accountStatus) || other.accountStatus == accountStatus)&&(identical(other.rejectionReason, rejectionReason) || other.rejectionReason == rejectionReason)&&(identical(other.profilePhotoUrl, profilePhotoUrl) || other.profilePhotoUrl == profilePhotoUrl)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,uniqueId,fullName,email,mobileNumber,role,isIm,isCentreHead,onBreak,dailySadhanaReminderEnabled,centre,group,counsellor,residenceStatus,accountStatus,rejectionReason,profilePhotoUrl,createdAt);

@override
String toString() {
  return 'ApiUserProfile(id: $id, uniqueId: $uniqueId, fullName: $fullName, email: $email, mobileNumber: $mobileNumber, role: $role, isIm: $isIm, isCentreHead: $isCentreHead, onBreak: $onBreak, dailySadhanaReminderEnabled: $dailySadhanaReminderEnabled, centre: $centre, group: $group, counsellor: $counsellor, residenceStatus: $residenceStatus, accountStatus: $accountStatus, rejectionReason: $rejectionReason, profilePhotoUrl: $profilePhotoUrl, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $ApiUserProfileCopyWith<$Res>  {
  factory $ApiUserProfileCopyWith(ApiUserProfile value, $Res Function(ApiUserProfile) _then) = _$ApiUserProfileCopyWithImpl;
@useResult
$Res call({
 String id, String uniqueId, String fullName, String? email, String mobileNumber, String role, bool isIm, bool isCentreHead, bool onBreak, bool dailySadhanaReminderEnabled, CentreSummary? centre, GroupSummary? group, CounsellorSummary? counsellor, String residenceStatus, String accountStatus, String? rejectionReason, String? profilePhotoUrl, DateTime createdAt
});


$CentreSummaryCopyWith<$Res>? get centre;$GroupSummaryCopyWith<$Res>? get group;$CounsellorSummaryCopyWith<$Res>? get counsellor;

}
/// @nodoc
class _$ApiUserProfileCopyWithImpl<$Res>
    implements $ApiUserProfileCopyWith<$Res> {
  _$ApiUserProfileCopyWithImpl(this._self, this._then);

  final ApiUserProfile _self;
  final $Res Function(ApiUserProfile) _then;

/// Create a copy of ApiUserProfile
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? uniqueId = null,Object? fullName = null,Object? email = freezed,Object? mobileNumber = null,Object? role = null,Object? isIm = null,Object? isCentreHead = null,Object? onBreak = null,Object? dailySadhanaReminderEnabled = null,Object? centre = freezed,Object? group = freezed,Object? counsellor = freezed,Object? residenceStatus = null,Object? accountStatus = null,Object? rejectionReason = freezed,Object? profilePhotoUrl = freezed,Object? createdAt = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,uniqueId: null == uniqueId ? _self.uniqueId : uniqueId // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,mobileNumber: null == mobileNumber ? _self.mobileNumber : mobileNumber // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String,isIm: null == isIm ? _self.isIm : isIm // ignore: cast_nullable_to_non_nullable
as bool,isCentreHead: null == isCentreHead ? _self.isCentreHead : isCentreHead // ignore: cast_nullable_to_non_nullable
as bool,onBreak: null == onBreak ? _self.onBreak : onBreak // ignore: cast_nullable_to_non_nullable
as bool,dailySadhanaReminderEnabled: null == dailySadhanaReminderEnabled ? _self.dailySadhanaReminderEnabled : dailySadhanaReminderEnabled // ignore: cast_nullable_to_non_nullable
as bool,centre: freezed == centre ? _self.centre : centre // ignore: cast_nullable_to_non_nullable
as CentreSummary?,group: freezed == group ? _self.group : group // ignore: cast_nullable_to_non_nullable
as GroupSummary?,counsellor: freezed == counsellor ? _self.counsellor : counsellor // ignore: cast_nullable_to_non_nullable
as CounsellorSummary?,residenceStatus: null == residenceStatus ? _self.residenceStatus : residenceStatus // ignore: cast_nullable_to_non_nullable
as String,accountStatus: null == accountStatus ? _self.accountStatus : accountStatus // ignore: cast_nullable_to_non_nullable
as String,rejectionReason: freezed == rejectionReason ? _self.rejectionReason : rejectionReason // ignore: cast_nullable_to_non_nullable
as String?,profilePhotoUrl: freezed == profilePhotoUrl ? _self.profilePhotoUrl : profilePhotoUrl // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}
/// Create a copy of ApiUserProfile
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CentreSummaryCopyWith<$Res>? get centre {
    if (_self.centre == null) {
    return null;
  }

  return $CentreSummaryCopyWith<$Res>(_self.centre!, (value) {
    return _then(_self.copyWith(centre: value));
  });
}/// Create a copy of ApiUserProfile
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GroupSummaryCopyWith<$Res>? get group {
    if (_self.group == null) {
    return null;
  }

  return $GroupSummaryCopyWith<$Res>(_self.group!, (value) {
    return _then(_self.copyWith(group: value));
  });
}/// Create a copy of ApiUserProfile
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CounsellorSummaryCopyWith<$Res>? get counsellor {
    if (_self.counsellor == null) {
    return null;
  }

  return $CounsellorSummaryCopyWith<$Res>(_self.counsellor!, (value) {
    return _then(_self.copyWith(counsellor: value));
  });
}
}


/// Adds pattern-matching-related methods to [ApiUserProfile].
extension ApiUserProfilePatterns on ApiUserProfile {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ApiUserProfile value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ApiUserProfile() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ApiUserProfile value)  $default,){
final _that = this;
switch (_that) {
case _ApiUserProfile():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ApiUserProfile value)?  $default,){
final _that = this;
switch (_that) {
case _ApiUserProfile() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String uniqueId,  String fullName,  String? email,  String mobileNumber,  String role,  bool isIm,  bool isCentreHead,  bool onBreak,  bool dailySadhanaReminderEnabled,  CentreSummary? centre,  GroupSummary? group,  CounsellorSummary? counsellor,  String residenceStatus,  String accountStatus,  String? rejectionReason,  String? profilePhotoUrl,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ApiUserProfile() when $default != null:
return $default(_that.id,_that.uniqueId,_that.fullName,_that.email,_that.mobileNumber,_that.role,_that.isIm,_that.isCentreHead,_that.onBreak,_that.dailySadhanaReminderEnabled,_that.centre,_that.group,_that.counsellor,_that.residenceStatus,_that.accountStatus,_that.rejectionReason,_that.profilePhotoUrl,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String uniqueId,  String fullName,  String? email,  String mobileNumber,  String role,  bool isIm,  bool isCentreHead,  bool onBreak,  bool dailySadhanaReminderEnabled,  CentreSummary? centre,  GroupSummary? group,  CounsellorSummary? counsellor,  String residenceStatus,  String accountStatus,  String? rejectionReason,  String? profilePhotoUrl,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _ApiUserProfile():
return $default(_that.id,_that.uniqueId,_that.fullName,_that.email,_that.mobileNumber,_that.role,_that.isIm,_that.isCentreHead,_that.onBreak,_that.dailySadhanaReminderEnabled,_that.centre,_that.group,_that.counsellor,_that.residenceStatus,_that.accountStatus,_that.rejectionReason,_that.profilePhotoUrl,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String uniqueId,  String fullName,  String? email,  String mobileNumber,  String role,  bool isIm,  bool isCentreHead,  bool onBreak,  bool dailySadhanaReminderEnabled,  CentreSummary? centre,  GroupSummary? group,  CounsellorSummary? counsellor,  String residenceStatus,  String accountStatus,  String? rejectionReason,  String? profilePhotoUrl,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _ApiUserProfile() when $default != null:
return $default(_that.id,_that.uniqueId,_that.fullName,_that.email,_that.mobileNumber,_that.role,_that.isIm,_that.isCentreHead,_that.onBreak,_that.dailySadhanaReminderEnabled,_that.centre,_that.group,_that.counsellor,_that.residenceStatus,_that.accountStatus,_that.rejectionReason,_that.profilePhotoUrl,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ApiUserProfile implements ApiUserProfile {
  const _ApiUserProfile({required this.id, required this.uniqueId, required this.fullName, this.email, required this.mobileNumber, required this.role, this.isIm = false, this.isCentreHead = false, this.onBreak = false, this.dailySadhanaReminderEnabled = true, this.centre, this.group, this.counsellor, required this.residenceStatus, required this.accountStatus, this.rejectionReason, this.profilePhotoUrl, required this.createdAt});
  factory _ApiUserProfile.fromJson(Map<String, dynamic> json) => _$ApiUserProfileFromJson(json);

@override final  String id;
@override final  String uniqueId;
@override final  String fullName;
@override final  String? email;
@override final  String mobileNumber;
@override final  String role;
@override@JsonKey() final  bool isIm;
@override@JsonKey() final  bool isCentreHead;
@override@JsonKey() final  bool onBreak;
@override@JsonKey() final  bool dailySadhanaReminderEnabled;
@override final  CentreSummary? centre;
@override final  GroupSummary? group;
@override final  CounsellorSummary? counsellor;
@override final  String residenceStatus;
@override final  String accountStatus;
@override final  String? rejectionReason;
@override final  String? profilePhotoUrl;
@override final  DateTime createdAt;

/// Create a copy of ApiUserProfile
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ApiUserProfileCopyWith<_ApiUserProfile> get copyWith => __$ApiUserProfileCopyWithImpl<_ApiUserProfile>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ApiUserProfileToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ApiUserProfile&&(identical(other.id, id) || other.id == id)&&(identical(other.uniqueId, uniqueId) || other.uniqueId == uniqueId)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.email, email) || other.email == email)&&(identical(other.mobileNumber, mobileNumber) || other.mobileNumber == mobileNumber)&&(identical(other.role, role) || other.role == role)&&(identical(other.isIm, isIm) || other.isIm == isIm)&&(identical(other.isCentreHead, isCentreHead) || other.isCentreHead == isCentreHead)&&(identical(other.onBreak, onBreak) || other.onBreak == onBreak)&&(identical(other.dailySadhanaReminderEnabled, dailySadhanaReminderEnabled) || other.dailySadhanaReminderEnabled == dailySadhanaReminderEnabled)&&(identical(other.centre, centre) || other.centre == centre)&&(identical(other.group, group) || other.group == group)&&(identical(other.counsellor, counsellor) || other.counsellor == counsellor)&&(identical(other.residenceStatus, residenceStatus) || other.residenceStatus == residenceStatus)&&(identical(other.accountStatus, accountStatus) || other.accountStatus == accountStatus)&&(identical(other.rejectionReason, rejectionReason) || other.rejectionReason == rejectionReason)&&(identical(other.profilePhotoUrl, profilePhotoUrl) || other.profilePhotoUrl == profilePhotoUrl)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,uniqueId,fullName,email,mobileNumber,role,isIm,isCentreHead,onBreak,dailySadhanaReminderEnabled,centre,group,counsellor,residenceStatus,accountStatus,rejectionReason,profilePhotoUrl,createdAt);

@override
String toString() {
  return 'ApiUserProfile(id: $id, uniqueId: $uniqueId, fullName: $fullName, email: $email, mobileNumber: $mobileNumber, role: $role, isIm: $isIm, isCentreHead: $isCentreHead, onBreak: $onBreak, dailySadhanaReminderEnabled: $dailySadhanaReminderEnabled, centre: $centre, group: $group, counsellor: $counsellor, residenceStatus: $residenceStatus, accountStatus: $accountStatus, rejectionReason: $rejectionReason, profilePhotoUrl: $profilePhotoUrl, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$ApiUserProfileCopyWith<$Res> implements $ApiUserProfileCopyWith<$Res> {
  factory _$ApiUserProfileCopyWith(_ApiUserProfile value, $Res Function(_ApiUserProfile) _then) = __$ApiUserProfileCopyWithImpl;
@override @useResult
$Res call({
 String id, String uniqueId, String fullName, String? email, String mobileNumber, String role, bool isIm, bool isCentreHead, bool onBreak, bool dailySadhanaReminderEnabled, CentreSummary? centre, GroupSummary? group, CounsellorSummary? counsellor, String residenceStatus, String accountStatus, String? rejectionReason, String? profilePhotoUrl, DateTime createdAt
});


@override $CentreSummaryCopyWith<$Res>? get centre;@override $GroupSummaryCopyWith<$Res>? get group;@override $CounsellorSummaryCopyWith<$Res>? get counsellor;

}
/// @nodoc
class __$ApiUserProfileCopyWithImpl<$Res>
    implements _$ApiUserProfileCopyWith<$Res> {
  __$ApiUserProfileCopyWithImpl(this._self, this._then);

  final _ApiUserProfile _self;
  final $Res Function(_ApiUserProfile) _then;

/// Create a copy of ApiUserProfile
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? uniqueId = null,Object? fullName = null,Object? email = freezed,Object? mobileNumber = null,Object? role = null,Object? isIm = null,Object? isCentreHead = null,Object? onBreak = null,Object? dailySadhanaReminderEnabled = null,Object? centre = freezed,Object? group = freezed,Object? counsellor = freezed,Object? residenceStatus = null,Object? accountStatus = null,Object? rejectionReason = freezed,Object? profilePhotoUrl = freezed,Object? createdAt = null,}) {
  return _then(_ApiUserProfile(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,uniqueId: null == uniqueId ? _self.uniqueId : uniqueId // ignore: cast_nullable_to_non_nullable
as String,fullName: null == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String,email: freezed == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String?,mobileNumber: null == mobileNumber ? _self.mobileNumber : mobileNumber // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String,isIm: null == isIm ? _self.isIm : isIm // ignore: cast_nullable_to_non_nullable
as bool,isCentreHead: null == isCentreHead ? _self.isCentreHead : isCentreHead // ignore: cast_nullable_to_non_nullable
as bool,onBreak: null == onBreak ? _self.onBreak : onBreak // ignore: cast_nullable_to_non_nullable
as bool,dailySadhanaReminderEnabled: null == dailySadhanaReminderEnabled ? _self.dailySadhanaReminderEnabled : dailySadhanaReminderEnabled // ignore: cast_nullable_to_non_nullable
as bool,centre: freezed == centre ? _self.centre : centre // ignore: cast_nullable_to_non_nullable
as CentreSummary?,group: freezed == group ? _self.group : group // ignore: cast_nullable_to_non_nullable
as GroupSummary?,counsellor: freezed == counsellor ? _self.counsellor : counsellor // ignore: cast_nullable_to_non_nullable
as CounsellorSummary?,residenceStatus: null == residenceStatus ? _self.residenceStatus : residenceStatus // ignore: cast_nullable_to_non_nullable
as String,accountStatus: null == accountStatus ? _self.accountStatus : accountStatus // ignore: cast_nullable_to_non_nullable
as String,rejectionReason: freezed == rejectionReason ? _self.rejectionReason : rejectionReason // ignore: cast_nullable_to_non_nullable
as String?,profilePhotoUrl: freezed == profilePhotoUrl ? _self.profilePhotoUrl : profilePhotoUrl // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

/// Create a copy of ApiUserProfile
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CentreSummaryCopyWith<$Res>? get centre {
    if (_self.centre == null) {
    return null;
  }

  return $CentreSummaryCopyWith<$Res>(_self.centre!, (value) {
    return _then(_self.copyWith(centre: value));
  });
}/// Create a copy of ApiUserProfile
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GroupSummaryCopyWith<$Res>? get group {
    if (_self.group == null) {
    return null;
  }

  return $GroupSummaryCopyWith<$Res>(_self.group!, (value) {
    return _then(_self.copyWith(group: value));
  });
}/// Create a copy of ApiUserProfile
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CounsellorSummaryCopyWith<$Res>? get counsellor {
    if (_self.counsellor == null) {
    return null;
  }

  return $CounsellorSummaryCopyWith<$Res>(_self.counsellor!, (value) {
    return _then(_self.copyWith(counsellor: value));
  });
}
}


/// @nodoc
mixin _$NotificationSettingsPayload {

 bool get dailySadhanaReminderEnabled;
/// Create a copy of NotificationSettingsPayload
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NotificationSettingsPayloadCopyWith<NotificationSettingsPayload> get copyWith => _$NotificationSettingsPayloadCopyWithImpl<NotificationSettingsPayload>(this as NotificationSettingsPayload, _$identity);

  /// Serializes this NotificationSettingsPayload to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationSettingsPayload&&(identical(other.dailySadhanaReminderEnabled, dailySadhanaReminderEnabled) || other.dailySadhanaReminderEnabled == dailySadhanaReminderEnabled));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,dailySadhanaReminderEnabled);

@override
String toString() {
  return 'NotificationSettingsPayload(dailySadhanaReminderEnabled: $dailySadhanaReminderEnabled)';
}


}

/// @nodoc
abstract mixin class $NotificationSettingsPayloadCopyWith<$Res>  {
  factory $NotificationSettingsPayloadCopyWith(NotificationSettingsPayload value, $Res Function(NotificationSettingsPayload) _then) = _$NotificationSettingsPayloadCopyWithImpl;
@useResult
$Res call({
 bool dailySadhanaReminderEnabled
});




}
/// @nodoc
class _$NotificationSettingsPayloadCopyWithImpl<$Res>
    implements $NotificationSettingsPayloadCopyWith<$Res> {
  _$NotificationSettingsPayloadCopyWithImpl(this._self, this._then);

  final NotificationSettingsPayload _self;
  final $Res Function(NotificationSettingsPayload) _then;

/// Create a copy of NotificationSettingsPayload
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? dailySadhanaReminderEnabled = null,}) {
  return _then(_self.copyWith(
dailySadhanaReminderEnabled: null == dailySadhanaReminderEnabled ? _self.dailySadhanaReminderEnabled : dailySadhanaReminderEnabled // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [NotificationSettingsPayload].
extension NotificationSettingsPayloadPatterns on NotificationSettingsPayload {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _NotificationSettingsPayload value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _NotificationSettingsPayload() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _NotificationSettingsPayload value)  $default,){
final _that = this;
switch (_that) {
case _NotificationSettingsPayload():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _NotificationSettingsPayload value)?  $default,){
final _that = this;
switch (_that) {
case _NotificationSettingsPayload() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool dailySadhanaReminderEnabled)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _NotificationSettingsPayload() when $default != null:
return $default(_that.dailySadhanaReminderEnabled);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool dailySadhanaReminderEnabled)  $default,) {final _that = this;
switch (_that) {
case _NotificationSettingsPayload():
return $default(_that.dailySadhanaReminderEnabled);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool dailySadhanaReminderEnabled)?  $default,) {final _that = this;
switch (_that) {
case _NotificationSettingsPayload() when $default != null:
return $default(_that.dailySadhanaReminderEnabled);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _NotificationSettingsPayload implements NotificationSettingsPayload {
  const _NotificationSettingsPayload({required this.dailySadhanaReminderEnabled});
  factory _NotificationSettingsPayload.fromJson(Map<String, dynamic> json) => _$NotificationSettingsPayloadFromJson(json);

@override final  bool dailySadhanaReminderEnabled;

/// Create a copy of NotificationSettingsPayload
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NotificationSettingsPayloadCopyWith<_NotificationSettingsPayload> get copyWith => __$NotificationSettingsPayloadCopyWithImpl<_NotificationSettingsPayload>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$NotificationSettingsPayloadToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _NotificationSettingsPayload&&(identical(other.dailySadhanaReminderEnabled, dailySadhanaReminderEnabled) || other.dailySadhanaReminderEnabled == dailySadhanaReminderEnabled));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,dailySadhanaReminderEnabled);

@override
String toString() {
  return 'NotificationSettingsPayload(dailySadhanaReminderEnabled: $dailySadhanaReminderEnabled)';
}


}

/// @nodoc
abstract mixin class _$NotificationSettingsPayloadCopyWith<$Res> implements $NotificationSettingsPayloadCopyWith<$Res> {
  factory _$NotificationSettingsPayloadCopyWith(_NotificationSettingsPayload value, $Res Function(_NotificationSettingsPayload) _then) = __$NotificationSettingsPayloadCopyWithImpl;
@override @useResult
$Res call({
 bool dailySadhanaReminderEnabled
});




}
/// @nodoc
class __$NotificationSettingsPayloadCopyWithImpl<$Res>
    implements _$NotificationSettingsPayloadCopyWith<$Res> {
  __$NotificationSettingsPayloadCopyWithImpl(this._self, this._then);

  final _NotificationSettingsPayload _self;
  final $Res Function(_NotificationSettingsPayload) _then;

/// Create a copy of NotificationSettingsPayload
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? dailySadhanaReminderEnabled = null,}) {
  return _then(_NotificationSettingsPayload(
dailySadhanaReminderEnabled: null == dailySadhanaReminderEnabled ? _self.dailySadhanaReminderEnabled : dailySadhanaReminderEnabled // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
