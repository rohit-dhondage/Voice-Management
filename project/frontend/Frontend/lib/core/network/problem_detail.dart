/// Validation field error matching `FieldError` in `openapi.yaml` (v0.2.0).
class FieldError {
  const FieldError({
    required this.field,
    required this.message,
  });

  final String field;
  final String message;

  factory FieldError.fromJson(Map<String, dynamic> json) {
    return FieldError(
      field: json['field'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );
  }
}

/// RFC 9457 error payload matching `ProblemDetail` in `openapi.yaml` (v0.2.0).
class ProblemDetail {
  const ProblemDetail({
    required this.type,
    required this.title,
    required this.status,
    required this.detail,
    this.instance,
    this.code,
    this.errors = const <FieldError>[],
  });

  final String type;
  final String title;
  final int status;
  final String detail;
  final String? instance;
  final String? code;
  final List<FieldError> errors;

  /// Returns a field-name → message map for inline form error rendering.
  Map<String, String> get fieldErrorMap => <String, String>{
        for (final error in errors)
          if (error.field.isNotEmpty) error.field: error.message,
      };

  factory ProblemDetail.fromJson(Map<String, dynamic> json) {
    final rawErrors = json['errors'];
    final rawDetail = json['detail']?.toString().trim();
    final rawMessage = json['message']?.toString().trim();
    final detail = (rawDetail != null && rawDetail.isNotEmpty)
        ? rawDetail
        : (rawMessage != null && rawMessage.isNotEmpty ? rawMessage : '');
    return ProblemDetail(
      type: json['type'] as String? ?? 'about:blank',
      title: json['title'] as String? ?? 'Error',
      status: (json['status'] as num?)?.toInt() ?? 500,
      detail: detail,
      instance: json['instance'] as String?,
      code: json['code'] as String?,
      errors: rawErrors is List
          ? rawErrors
              .whereType<Map<String, dynamic>>()
              .map(FieldError.fromJson)
              .toList(growable: false)
          : const <FieldError>[],
    );
  }
}
