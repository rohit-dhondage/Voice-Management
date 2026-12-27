// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'counsellor_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CounsellorSummary {

 String get id; String get name; String? get centreId; String? get centreName;
/// Create a copy of CounsellorSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CounsellorSummaryCopyWith<CounsellorSummary> get copyWith => _$CounsellorSummaryCopyWithImpl<CounsellorSummary>(this as CounsellorSummary, _$identity);

  /// Serializes this CounsellorSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CounsellorSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.centreId, centreId) || other.centreId == centreId)&&(identical(other.centreName, centreName) || other.centreName == centreName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,centreId,centreName);

@override
String toString() {
  return 'CounsellorSummary(id: $id, name: $name, centreId: $centreId, centreName: $centreName)';
}


}

/// @nodoc
abstract mixin class $CounsellorSummaryCopyWith<$Res>  {
  factory $CounsellorSummaryCopyWith(CounsellorSummary value, $Res Function(CounsellorSummary) _then) = _$CounsellorSummaryCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? centreId, String? centreName
});




}
/// @nodoc
class _$CounsellorSummaryCopyWithImpl<$Res>
    implements $CounsellorSummaryCopyWith<$Res> {
  _$CounsellorSummaryCopyWithImpl(this._self, this._then);

  final CounsellorSummary _self;
  final $Res Function(CounsellorSummary) _then;

/// Create a copy of CounsellorSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? centreId = freezed,Object? centreName = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,centreId: freezed == centreId ? _self.centreId : centreId // ignore: cast_nullable_to_non_nullable
as String?,centreName: freezed == centreName ? _self.centreName : centreName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [CounsellorSummary].
extension CounsellorSummaryPatterns on CounsellorSummary {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CounsellorSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CounsellorSummary() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CounsellorSummary value)  $default,){
final _that = this;
switch (_that) {
case _CounsellorSummary():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CounsellorSummary value)?  $default,){
final _that = this;
switch (_that) {
case _CounsellorSummary() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String? centreId,  String? centreName)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CounsellorSummary() when $default != null:
return $default(_that.id,_that.name,_that.centreId,_that.centreName);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String? centreId,  String? centreName)  $default,) {final _that = this;
switch (_that) {
case _CounsellorSummary():
return $default(_that.id,_that.name,_that.centreId,_that.centreName);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String? centreId,  String? centreName)?  $default,) {final _that = this;
switch (_that) {
case _CounsellorSummary() when $default != null:
return $default(_that.id,_that.name,_that.centreId,_that.centreName);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CounsellorSummary implements CounsellorSummary {
  const _CounsellorSummary({required this.id, required this.name, this.centreId, this.centreName});
  factory _CounsellorSummary.fromJson(Map<String, dynamic> json) => _$CounsellorSummaryFromJson(json);

@override final  String id;
@override final  String name;
@override final  String? centreId;
@override final  String? centreName;

/// Create a copy of CounsellorSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CounsellorSummaryCopyWith<_CounsellorSummary> get copyWith => __$CounsellorSummaryCopyWithImpl<_CounsellorSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CounsellorSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CounsellorSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.centreId, centreId) || other.centreId == centreId)&&(identical(other.centreName, centreName) || other.centreName == centreName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,centreId,centreName);

@override
String toString() {
  return 'CounsellorSummary(id: $id, name: $name, centreId: $centreId, centreName: $centreName)';
}


}

/// @nodoc
abstract mixin class _$CounsellorSummaryCopyWith<$Res> implements $CounsellorSummaryCopyWith<$Res> {
  factory _$CounsellorSummaryCopyWith(_CounsellorSummary value, $Res Function(_CounsellorSummary) _then) = __$CounsellorSummaryCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? centreId, String? centreName
});




}
/// @nodoc
class __$CounsellorSummaryCopyWithImpl<$Res>
    implements _$CounsellorSummaryCopyWith<$Res> {
  __$CounsellorSummaryCopyWithImpl(this._self, this._then);

  final _CounsellorSummary _self;
  final $Res Function(_CounsellorSummary) _then;

/// Create a copy of CounsellorSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? centreId = freezed,Object? centreName = freezed,}) {
  return _then(_CounsellorSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,centreId: freezed == centreId ? _self.centreId : centreId // ignore: cast_nullable_to_non_nullable
as String?,centreName: freezed == centreName ? _self.centreName : centreName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$ApiCounsellorChangeRequest {

 String get id; String get devoteeId; String get currentCounsellorId; String get requestedCounsellorId; String? get requestedCounsellorName; String get status; String? get reason; String? get decisionReason; DateTime get createdAt; DateTime? get updatedAt;
/// Create a copy of ApiCounsellorChangeRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ApiCounsellorChangeRequestCopyWith<ApiCounsellorChangeRequest> get copyWith => _$ApiCounsellorChangeRequestCopyWithImpl<ApiCounsellorChangeRequest>(this as ApiCounsellorChangeRequest, _$identity);

  /// Serializes this ApiCounsellorChangeRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ApiCounsellorChangeRequest&&(identical(other.id, id) || other.id == id)&&(identical(other.devoteeId, devoteeId) || other.devoteeId == devoteeId)&&(identical(other.currentCounsellorId, currentCounsellorId) || other.currentCounsellorId == currentCounsellorId)&&(identical(other.requestedCounsellorId, requestedCounsellorId) || other.requestedCounsellorId == requestedCounsellorId)&&(identical(other.requestedCounsellorName, requestedCounsellorName) || other.requestedCounsellorName == requestedCounsellorName)&&(identical(other.status, status) || other.status == status)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.decisionReason, decisionReason) || other.decisionReason == decisionReason)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,devoteeId,currentCounsellorId,requestedCounsellorId,requestedCounsellorName,status,reason,decisionReason,createdAt,updatedAt);

@override
String toString() {
  return 'ApiCounsellorChangeRequest(id: $id, devoteeId: $devoteeId, currentCounsellorId: $currentCounsellorId, requestedCounsellorId: $requestedCounsellorId, requestedCounsellorName: $requestedCounsellorName, status: $status, reason: $reason, decisionReason: $decisionReason, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class $ApiCounsellorChangeRequestCopyWith<$Res>  {
  factory $ApiCounsellorChangeRequestCopyWith(ApiCounsellorChangeRequest value, $Res Function(ApiCounsellorChangeRequest) _then) = _$ApiCounsellorChangeRequestCopyWithImpl;
@useResult
$Res call({
 String id, String devoteeId, String currentCounsellorId, String requestedCounsellorId, String? requestedCounsellorName, String status, String? reason, String? decisionReason, DateTime createdAt, DateTime? updatedAt
});




}
/// @nodoc
class _$ApiCounsellorChangeRequestCopyWithImpl<$Res>
    implements $ApiCounsellorChangeRequestCopyWith<$Res> {
  _$ApiCounsellorChangeRequestCopyWithImpl(this._self, this._then);

  final ApiCounsellorChangeRequest _self;
  final $Res Function(ApiCounsellorChangeRequest) _then;

/// Create a copy of ApiCounsellorChangeRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? devoteeId = null,Object? currentCounsellorId = null,Object? requestedCounsellorId = null,Object? requestedCounsellorName = freezed,Object? status = null,Object? reason = freezed,Object? decisionReason = freezed,Object? createdAt = null,Object? updatedAt = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,devoteeId: null == devoteeId ? _self.devoteeId : devoteeId // ignore: cast_nullable_to_non_nullable
as String,currentCounsellorId: null == currentCounsellorId ? _self.currentCounsellorId : currentCounsellorId // ignore: cast_nullable_to_non_nullable
as String,requestedCounsellorId: null == requestedCounsellorId ? _self.requestedCounsellorId : requestedCounsellorId // ignore: cast_nullable_to_non_nullable
as String,requestedCounsellorName: freezed == requestedCounsellorName ? _self.requestedCounsellorName : requestedCounsellorName // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,decisionReason: freezed == decisionReason ? _self.decisionReason : decisionReason // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [ApiCounsellorChangeRequest].
extension ApiCounsellorChangeRequestPatterns on ApiCounsellorChangeRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ApiCounsellorChangeRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ApiCounsellorChangeRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ApiCounsellorChangeRequest value)  $default,){
final _that = this;
switch (_that) {
case _ApiCounsellorChangeRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ApiCounsellorChangeRequest value)?  $default,){
final _that = this;
switch (_that) {
case _ApiCounsellorChangeRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String devoteeId,  String currentCounsellorId,  String requestedCounsellorId,  String? requestedCounsellorName,  String status,  String? reason,  String? decisionReason,  DateTime createdAt,  DateTime? updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ApiCounsellorChangeRequest() when $default != null:
return $default(_that.id,_that.devoteeId,_that.currentCounsellorId,_that.requestedCounsellorId,_that.requestedCounsellorName,_that.status,_that.reason,_that.decisionReason,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String devoteeId,  String currentCounsellorId,  String requestedCounsellorId,  String? requestedCounsellorName,  String status,  String? reason,  String? decisionReason,  DateTime createdAt,  DateTime? updatedAt)  $default,) {final _that = this;
switch (_that) {
case _ApiCounsellorChangeRequest():
return $default(_that.id,_that.devoteeId,_that.currentCounsellorId,_that.requestedCounsellorId,_that.requestedCounsellorName,_that.status,_that.reason,_that.decisionReason,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String devoteeId,  String currentCounsellorId,  String requestedCounsellorId,  String? requestedCounsellorName,  String status,  String? reason,  String? decisionReason,  DateTime createdAt,  DateTime? updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _ApiCounsellorChangeRequest() when $default != null:
return $default(_that.id,_that.devoteeId,_that.currentCounsellorId,_that.requestedCounsellorId,_that.requestedCounsellorName,_that.status,_that.reason,_that.decisionReason,_that.createdAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ApiCounsellorChangeRequest implements ApiCounsellorChangeRequest {
  const _ApiCounsellorChangeRequest({required this.id, required this.devoteeId, required this.currentCounsellorId, required this.requestedCounsellorId, this.requestedCounsellorName, required this.status, this.reason, this.decisionReason, required this.createdAt, this.updatedAt});
  factory _ApiCounsellorChangeRequest.fromJson(Map<String, dynamic> json) => _$ApiCounsellorChangeRequestFromJson(json);

@override final  String id;
@override final  String devoteeId;
@override final  String currentCounsellorId;
@override final  String requestedCounsellorId;
@override final  String? requestedCounsellorName;
@override final  String status;
@override final  String? reason;
@override final  String? decisionReason;
@override final  DateTime createdAt;
@override final  DateTime? updatedAt;

/// Create a copy of ApiCounsellorChangeRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ApiCounsellorChangeRequestCopyWith<_ApiCounsellorChangeRequest> get copyWith => __$ApiCounsellorChangeRequestCopyWithImpl<_ApiCounsellorChangeRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ApiCounsellorChangeRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ApiCounsellorChangeRequest&&(identical(other.id, id) || other.id == id)&&(identical(other.devoteeId, devoteeId) || other.devoteeId == devoteeId)&&(identical(other.currentCounsellorId, currentCounsellorId) || other.currentCounsellorId == currentCounsellorId)&&(identical(other.requestedCounsellorId, requestedCounsellorId) || other.requestedCounsellorId == requestedCounsellorId)&&(identical(other.requestedCounsellorName, requestedCounsellorName) || other.requestedCounsellorName == requestedCounsellorName)&&(identical(other.status, status) || other.status == status)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.decisionReason, decisionReason) || other.decisionReason == decisionReason)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,devoteeId,currentCounsellorId,requestedCounsellorId,requestedCounsellorName,status,reason,decisionReason,createdAt,updatedAt);

@override
String toString() {
  return 'ApiCounsellorChangeRequest(id: $id, devoteeId: $devoteeId, currentCounsellorId: $currentCounsellorId, requestedCounsellorId: $requestedCounsellorId, requestedCounsellorName: $requestedCounsellorName, status: $status, reason: $reason, decisionReason: $decisionReason, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$ApiCounsellorChangeRequestCopyWith<$Res> implements $ApiCounsellorChangeRequestCopyWith<$Res> {
  factory _$ApiCounsellorChangeRequestCopyWith(_ApiCounsellorChangeRequest value, $Res Function(_ApiCounsellorChangeRequest) _then) = __$ApiCounsellorChangeRequestCopyWithImpl;
@override @useResult
$Res call({
 String id, String devoteeId, String currentCounsellorId, String requestedCounsellorId, String? requestedCounsellorName, String status, String? reason, String? decisionReason, DateTime createdAt, DateTime? updatedAt
});




}
/// @nodoc
class __$ApiCounsellorChangeRequestCopyWithImpl<$Res>
    implements _$ApiCounsellorChangeRequestCopyWith<$Res> {
  __$ApiCounsellorChangeRequestCopyWithImpl(this._self, this._then);

  final _ApiCounsellorChangeRequest _self;
  final $Res Function(_ApiCounsellorChangeRequest) _then;

/// Create a copy of ApiCounsellorChangeRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? devoteeId = null,Object? currentCounsellorId = null,Object? requestedCounsellorId = null,Object? requestedCounsellorName = freezed,Object? status = null,Object? reason = freezed,Object? decisionReason = freezed,Object? createdAt = null,Object? updatedAt = freezed,}) {
  return _then(_ApiCounsellorChangeRequest(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,devoteeId: null == devoteeId ? _self.devoteeId : devoteeId // ignore: cast_nullable_to_non_nullable
as String,currentCounsellorId: null == currentCounsellorId ? _self.currentCounsellorId : currentCounsellorId // ignore: cast_nullable_to_non_nullable
as String,requestedCounsellorId: null == requestedCounsellorId ? _self.requestedCounsellorId : requestedCounsellorId // ignore: cast_nullable_to_non_nullable
as String,requestedCounsellorName: freezed == requestedCounsellorName ? _self.requestedCounsellorName : requestedCounsellorName // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,decisionReason: freezed == decisionReason ? _self.decisionReason : decisionReason // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
