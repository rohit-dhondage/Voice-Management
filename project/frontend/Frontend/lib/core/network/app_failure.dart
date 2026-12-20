import 'problem_detail.dart';

/// Safe, human-readable error representation used across all repositories
/// and UI layers. Raw exceptions, stack traces, and JSON are never exposed.
sealed class AppFailure {
  const AppFailure({
    required this.message,
    this.code,
    this.fieldErrors = const <String, String>{},
  });

  final String message;
  final String? code;
  final Map<String, String> fieldErrors;

  bool get isOffline => this is NetworkFailure && (this as NetworkFailure).offline;

  factory AppFailure.fromProblemDetail(ProblemDetail problem) {
    return switch (problem.status) {
      400 || 422 => ValidationFailure(
          message: problem.detail.isNotEmpty
              ? problem.detail
              : 'Please check the highlighted fields and try again.',
          code: problem.code,
          fieldErrors: problem.fieldErrorMap,
        ),
      401 => UnauthorizedFailure(
          message: problem.detail.isNotEmpty
              ? problem.detail
              : 'Your session has expired. Please sign in again.',
          code: problem.code,
          fieldErrors: problem.fieldErrorMap,
        ),
      403 => ForbiddenFailure(
          message: problem.detail.isNotEmpty
              ? problem.detail
              : 'You do not have permission to perform this action.',
          code: problem.code,
        ),
      404 => NotFoundFailure(
          message: problem.detail.isNotEmpty
              ? problem.detail
              : 'The requested item could not be found.',
          code: problem.code,
        ),
      409 => ConflictFailure(
          message: problem.detail.isNotEmpty
              ? problem.detail
              : 'This action conflicts with the current state.',
          code: problem.code,
          fieldErrors: problem.fieldErrorMap,
        ),
      429 => RateLimitFailure(
          message: problem.detail.isNotEmpty
              ? problem.detail
              : 'Too many requests. Please wait a moment and try again.',
          code: problem.code,
        ),
      _ => ServerFailure(
          message:
              'Something went wrong on the server. Please try again shortly.',
          code: problem.code,
        ),
    };
  }
}

final class NetworkFailure extends AppFailure {
  const NetworkFailure({
    super.message = 'Unable to connect. Please check your internet connection.',
    this.offline = true,
  });

  final bool offline;
}

final class ValidationFailure extends AppFailure {
  const ValidationFailure({
    required super.message,
    super.code,
    super.fieldErrors,
  });
}

final class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure({
    required super.message,
    super.code,
    super.fieldErrors,
  });
}

final class ForbiddenFailure extends AppFailure {
  const ForbiddenFailure({required super.message, super.code});
}

final class NotFoundFailure extends AppFailure {
  const NotFoundFailure({required super.message, super.code});
}

final class ConflictFailure extends AppFailure {
  const ConflictFailure({
    required super.message,
    super.code,
    super.fieldErrors,
  });
}

final class RateLimitFailure extends AppFailure {
  const RateLimitFailure({required super.message, super.code});
}

final class ServerFailure extends AppFailure {
  const ServerFailure({required super.message, super.code});
}

final class UnexpectedFailure extends AppFailure {
  const UnexpectedFailure({
    super.message = 'Something went wrong. Please try again.',
  });
}
