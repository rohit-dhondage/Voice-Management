import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../network/api_response.dart';
import '../network/app_failure.dart';
import '../network/dio_client.dart';
import '../utils/server_clock.dart';
import 'app_config_models.dart';
import 'app_env.dart';

sealed class AppConfigResult {
  const AppConfigResult();
}

final class AppConfigSuccess extends AppConfigResult {
  const AppConfigSuccess(this.config);

  final AppConfig config;
}

final class AppConfigError extends AppConfigResult {
  const AppConfigError(this.failure);

  final AppFailure failure;
}

/// Repository interface for `GET /api/v1/app/config`.
abstract interface class AppConfigRepository {
  Future<AppConfigResult> fetchConfig();
}

/// Mock implementation used while `USE_MOCK=true`.
class MockAppConfigRepository implements AppConfigRepository {
  MockAppConfigRepository({
    this.maintenanceMode = false,
    this.minimumAppVersion = '0.1.0',
    this.maintenanceMessage,
    DateTime Function()? clock,
  }) : _clock = clock ?? _defaultUtcNow;

  static DateTime _defaultUtcNow() => DateTime.now().toUtc();

  final bool maintenanceMode;
  final String minimumAppVersion;
  final String? maintenanceMessage;
  final DateTime Function() _clock;

  @override
  Future<AppConfigResult> fetchConfig() async {
    return AppConfigSuccess(
      AppConfig(
        serverTimeUtc: _clock().toUtc(),
        minimumAppVersion: minimumAppVersion,
        maintenanceMode: maintenanceMode,
        maintenanceMessage: maintenanceMessage,
      ),
    );
  }
}

/// Real Dio implementation calling `GET /api/v1/app/config`.
class DioAppConfigRepository implements AppConfigRepository {
  DioAppConfigRepository(this._dio);

  final Dio _dio;

  @override
  Future<AppConfigResult> fetchConfig() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/app/config');
      final body = response.data;
      if (body == null) {
        return const AppConfigError(
          ServerFailure(message: 'Empty response from app config endpoint.'),
        );
      }
      final wrapped = ApiResponse<AppConfig>.fromJson(
        body,
        (raw) => AppConfig.fromJson(raw as Map<String, dynamic>),
      );
      return AppConfigSuccess(wrapped.data);
    } on DioException catch (err) {
      return AppConfigError(AppFailure.fromDioException(err));
    } catch (_) {
      return const AppConfigError(UnexpectedFailure());
    }
  }
}

final appConfigRepositoryProvider = Provider<AppConfigRepository>((ref) {
  if (AppEnv.useMock) {
    return MockAppConfigRepository();
  }
  return DioAppConfigRepository(ref.watch(dioProvider));
});

/// Returns the installed app version string via `package_info_plus`.
final appVersionProvider = FutureProvider<String>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return info.version;
});

/// Startup & refresh state driving maintenance and forced-update gates.
class AppConfigState {
  const AppConfigState({
    this.config,
    this.installedVersion,
    this.isLoading = false,
    this.errorMessage,
  });

  final AppConfig? config;
  final String? installedVersion;
  final bool isLoading;
  final String? errorMessage;

  bool get maintenanceMode => config?.maintenanceMode ?? false;

  bool get updateRequired {
    final cfg = config;
    final current = installedVersion;
    if (cfg == null || current == null || current.isEmpty) return false;
    return isVersionBelowMinimum(current, cfg.minimumAppVersion);
  }

  AppConfigState copyWith({
    AppConfig? config,
    String? installedVersion,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AppConfigState(
      config: config ?? this.config,
      installedVersion: installedVersion ?? this.installedVersion,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AppConfigController extends Notifier<AppConfigState> {
  @override
  AppConfigState build() {
    Future<void>.microtask(load);
    return const AppConfigState(isLoading: true);
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);

    String? version = state.installedVersion;
    if (version == null) {
      try {
        version = await ref.read(appVersionProvider.future);
      } catch (_) {
        version = null;
      }
    }

    final result = await ref.read(appConfigRepositoryProvider).fetchConfig();
    switch (result) {
      case AppConfigSuccess(:final config):
        ref
            .read(serverClockProvider.notifier)
            .syncFromServerUtc(config.serverTimeUtc);
        state = state.copyWith(
          config: config,
          installedVersion: version,
          isLoading: false,
          clearError: true,
        );
      case AppConfigError(:final failure):
        state = state.copyWith(
          installedVersion: version,
          isLoading: false,
          errorMessage: failure.message,
        );
    }
  }
}

final appConfigControllerProvider =
    NotifierProvider<AppConfigController, AppConfigState>(
  AppConfigController.new,
);
