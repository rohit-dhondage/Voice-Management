// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'centre_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CentreSummary {

 String get id; String get name; bool? get hasActiveHeadPreacher;
/// Create a copy of CentreSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CentreSummaryCopyWith<CentreSummary> get copyWith => _$CentreSummaryCopyWithImpl<CentreSummary>(this as CentreSummary, _$identity);

  /// Serializes this CentreSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CentreSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.hasActiveHeadPreacher, hasActiveHeadPreacher) || other.hasActiveHeadPreacher == hasActiveHeadPreacher));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,hasActiveHeadPreacher);

@override
String toString() {
  return 'CentreSummary(id: $id, name: $name, hasActiveHeadPreacher: $hasActiveHeadPreacher)';
}


}

/// @nodoc
abstract mixin class $CentreSummaryCopyWith<$Res>  {
  factory $CentreSummaryCopyWith(CentreSummary value, $Res Function(CentreSummary) _then) = _$CentreSummaryCopyWithImpl;
@useResult
$Res call({
 String id, String name, bool? hasActiveHeadPreacher
});




}
/// @nodoc
class _$CentreSummaryCopyWithImpl<$Res>
    implements $CentreSummaryCopyWith<$Res> {
  _$CentreSummaryCopyWithImpl(this._self, this._then);

  final CentreSummary _self;
  final $Res Function(CentreSummary) _then;

/// Create a copy of CentreSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? hasActiveHeadPreacher = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,hasActiveHeadPreacher: freezed == hasActiveHeadPreacher ? _self.hasActiveHeadPreacher : hasActiveHeadPreacher // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [CentreSummary].
extension CentreSummaryPatterns on CentreSummary {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CentreSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CentreSummary() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CentreSummary value)  $default,){
final _that = this;
switch (_that) {
case _CentreSummary():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CentreSummary value)?  $default,){
final _that = this;
switch (_that) {
case _CentreSummary() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  bool? hasActiveHeadPreacher)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CentreSummary() when $default != null:
return $default(_that.id,_that.name,_that.hasActiveHeadPreacher);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  bool? hasActiveHeadPreacher)  $default,) {final _that = this;
switch (_that) {
case _CentreSummary():
return $default(_that.id,_that.name,_that.hasActiveHeadPreacher);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  bool? hasActiveHeadPreacher)?  $default,) {final _that = this;
switch (_that) {
case _CentreSummary() when $default != null:
return $default(_that.id,_that.name,_that.hasActiveHeadPreacher);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CentreSummary implements CentreSummary {
  const _CentreSummary({required this.id, required this.name, this.hasActiveHeadPreacher});
  factory _CentreSummary.fromJson(Map<String, dynamic> json) => _$CentreSummaryFromJson(json);

@override final  String id;
@override final  String name;
@override final  bool? hasActiveHeadPreacher;

/// Create a copy of CentreSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CentreSummaryCopyWith<_CentreSummary> get copyWith => __$CentreSummaryCopyWithImpl<_CentreSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CentreSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CentreSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.hasActiveHeadPreacher, hasActiveHeadPreacher) || other.hasActiveHeadPreacher == hasActiveHeadPreacher));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,hasActiveHeadPreacher);

@override
String toString() {
  return 'CentreSummary(id: $id, name: $name, hasActiveHeadPreacher: $hasActiveHeadPreacher)';
}


}

/// @nodoc
abstract mixin class _$CentreSummaryCopyWith<$Res> implements $CentreSummaryCopyWith<$Res> {
  factory _$CentreSummaryCopyWith(_CentreSummary value, $Res Function(_CentreSummary) _then) = __$CentreSummaryCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, bool? hasActiveHeadPreacher
});




}
/// @nodoc
class __$CentreSummaryCopyWithImpl<$Res>
    implements _$CentreSummaryCopyWith<$Res> {
  __$CentreSummaryCopyWithImpl(this._self, this._then);

  final _CentreSummary _self;
  final $Res Function(_CentreSummary) _then;

/// Create a copy of CentreSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? hasActiveHeadPreacher = freezed,}) {
  return _then(_CentreSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,hasActiveHeadPreacher: freezed == hasActiveHeadPreacher ? _self.hasActiveHeadPreacher : hasActiveHeadPreacher // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}


}


/// @nodoc
mixin _$CentreDetail {

 String get id; String get name; bool? get hasActiveHeadPreacher; String? get city; bool get active;
/// Create a copy of CentreDetail
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CentreDetailCopyWith<CentreDetail> get copyWith => _$CentreDetailCopyWithImpl<CentreDetail>(this as CentreDetail, _$identity);

  /// Serializes this CentreDetail to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CentreDetail&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.hasActiveHeadPreacher, hasActiveHeadPreacher) || other.hasActiveHeadPreacher == hasActiveHeadPreacher)&&(identical(other.city, city) || other.city == city)&&(identical(other.active, active) || other.active == active));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,hasActiveHeadPreacher,city,active);

@override
String toString() {
  return 'CentreDetail(id: $id, name: $name, hasActiveHeadPreacher: $hasActiveHeadPreacher, city: $city, active: $active)';
}


}

/// @nodoc
abstract mixin class $CentreDetailCopyWith<$Res>  {
  factory $CentreDetailCopyWith(CentreDetail value, $Res Function(CentreDetail) _then) = _$CentreDetailCopyWithImpl;
@useResult
$Res call({
 String id, String name, bool? hasActiveHeadPreacher, String? city, bool active
});




}
/// @nodoc
class _$CentreDetailCopyWithImpl<$Res>
    implements $CentreDetailCopyWith<$Res> {
  _$CentreDetailCopyWithImpl(this._self, this._then);

  final CentreDetail _self;
  final $Res Function(CentreDetail) _then;

/// Create a copy of CentreDetail
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? hasActiveHeadPreacher = freezed,Object? city = freezed,Object? active = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,hasActiveHeadPreacher: freezed == hasActiveHeadPreacher ? _self.hasActiveHeadPreacher : hasActiveHeadPreacher // ignore: cast_nullable_to_non_nullable
as bool?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [CentreDetail].
extension CentreDetailPatterns on CentreDetail {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CentreDetail value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CentreDetail() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CentreDetail value)  $default,){
final _that = this;
switch (_that) {
case _CentreDetail():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CentreDetail value)?  $default,){
final _that = this;
switch (_that) {
case _CentreDetail() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  bool? hasActiveHeadPreacher,  String? city,  bool active)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CentreDetail() when $default != null:
return $default(_that.id,_that.name,_that.hasActiveHeadPreacher,_that.city,_that.active);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  bool? hasActiveHeadPreacher,  String? city,  bool active)  $default,) {final _that = this;
switch (_that) {
case _CentreDetail():
return $default(_that.id,_that.name,_that.hasActiveHeadPreacher,_that.city,_that.active);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  bool? hasActiveHeadPreacher,  String? city,  bool active)?  $default,) {final _that = this;
switch (_that) {
case _CentreDetail() when $default != null:
return $default(_that.id,_that.name,_that.hasActiveHeadPreacher,_that.city,_that.active);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CentreDetail implements CentreDetail {
  const _CentreDetail({required this.id, required this.name, this.hasActiveHeadPreacher, this.city, required this.active});
  factory _CentreDetail.fromJson(Map<String, dynamic> json) => _$CentreDetailFromJson(json);

@override final  String id;
@override final  String name;
@override final  bool? hasActiveHeadPreacher;
@override final  String? city;
@override final  bool active;

/// Create a copy of CentreDetail
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CentreDetailCopyWith<_CentreDetail> get copyWith => __$CentreDetailCopyWithImpl<_CentreDetail>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CentreDetailToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CentreDetail&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.hasActiveHeadPreacher, hasActiveHeadPreacher) || other.hasActiveHeadPreacher == hasActiveHeadPreacher)&&(identical(other.city, city) || other.city == city)&&(identical(other.active, active) || other.active == active));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,hasActiveHeadPreacher,city,active);

@override
String toString() {
  return 'CentreDetail(id: $id, name: $name, hasActiveHeadPreacher: $hasActiveHeadPreacher, city: $city, active: $active)';
}


}

/// @nodoc
abstract mixin class _$CentreDetailCopyWith<$Res> implements $CentreDetailCopyWith<$Res> {
  factory _$CentreDetailCopyWith(_CentreDetail value, $Res Function(_CentreDetail) _then) = __$CentreDetailCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, bool? hasActiveHeadPreacher, String? city, bool active
});




}
/// @nodoc
class __$CentreDetailCopyWithImpl<$Res>
    implements _$CentreDetailCopyWith<$Res> {
  __$CentreDetailCopyWithImpl(this._self, this._then);

  final _CentreDetail _self;
  final $Res Function(_CentreDetail) _then;

/// Create a copy of CentreDetail
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? hasActiveHeadPreacher = freezed,Object? city = freezed,Object? active = null,}) {
  return _then(_CentreDetail(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,hasActiveHeadPreacher: freezed == hasActiveHeadPreacher ? _self.hasActiveHeadPreacher : hasActiveHeadPreacher // ignore: cast_nullable_to_non_nullable
as bool?,city: freezed == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String?,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
