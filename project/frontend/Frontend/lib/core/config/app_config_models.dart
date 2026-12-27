import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_config_models.freezed.dart';
part 'app_config_models.g.dart';

/// Server app configuration matching `AppConfigData` in `openapi.yaml` (v0.5.0).
@freezed
abstract class AppConfig with _$AppConfig {
  const factory AppConfig({
    required DateTime serverTimeUtc,
    required String minimumAppVersion,
    required bool maintenanceMode,
    String? maintenanceMessage,
  }) = _AppConfig;

  factory AppConfig.fromJson(Map<String, dynamic> json) =>
      _$AppConfigFromJson(json);
}

/// Compares dot-separated semantic versions (e.g. `0.1.0` vs `1.0.0`).
/// Returns `true` when [currentVersion] is strictly older than [minimumVersion].
bool isVersionBelowMinimum(String currentVersion, String minimumVersion) {
  List<int> parse(String raw) {
    final core = raw.split('+').first.split('-').first.trim();
    return core
        .split('.')
        .map((part) => int.tryParse(part) ?? 0)
        .toList(growable: false);
  }

  final cur = parse(currentVersion);
  final min = parse(minimumVersion);
  final maxLen = cur.length > min.length ? cur.length : min.length;
  for (var i = 0; i < maxLen; i++) {
    final c = i < cur.length ? cur[i] : 0;
    final m = i < min.length ? min[i] : 0;
    if (c < m) return true;
    if (c > m) return false;
  }
  return false;
}
