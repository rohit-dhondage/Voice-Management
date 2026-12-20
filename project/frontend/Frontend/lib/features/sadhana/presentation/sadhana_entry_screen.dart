import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_tokens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/widgets/widgets.dart';
import '../data/sadhana_dtos.dart';
import '../domain/sadhana_models.dart';
import 'sadhana_controller.dart';

/// Config-driven Sadhana Card entry form built dynamically from
/// `GET /sadhana/activities`.
///
/// - Clients submit raw activity values ONLY — never scores.
/// - Displays a prominent read-only banner when the week is permanently locked.
/// - Warns before discarding unsaved edits on Android back navigation.
class SadhanaEntryScreen extends ConsumerStatefulWidget {
  const SadhanaEntryScreen({
    super.key,
    required this.entryDate,
  });

  final DateTime entryDate;

  @override
  ConsumerState<SadhanaEntryScreen> createState() => _SadhanaEntryScreenState();
}

class _SadhanaEntryScreenState extends ConsumerState<SadhanaEntryScreen> {
  final Map<String, Object?> _values = <String, Object?>{};
  final Map<String, TextEditingController> _controllers =
      <String, TextEditingController>{};
  final Map<String, String> _fieldErrors = <String, String>{};
  final TextEditingController _remarksController = TextEditingController();
  final TextEditingController _correctionReasonController =
      TextEditingController();

  bool _initialized = false;
  bool _isDirty = false;
  bool _isSubmitting = false;
  String? _generalError;
  bool _isOfflineError = false;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    _remarksController.dispose();
    _correctionReasonController.dispose();
    super.dispose();
  }

  void _initFromDefinitions(
    List<SadhanaActivityDefinition> definitions,
    SadhanaEntry? existing,
  ) {
    if (_initialized) return;
    _initialized = true;

    final existingById = <String, Object>{
      if (existing != null)
        for (final v in existing.activities) v.activityId: v.value,
    };

    for (final def in definitions) {
      final raw = existingById[def.id];
      switch (def.valueType) {
        case SadhanaValueType.boolean:
          _values[def.id] = raw is bool ? raw : false;
        case SadhanaValueType.integer:
          final intVal = raw is num ? raw.toInt() : 0;
          _values[def.id] = intVal;
          _controllers[def.id] = TextEditingController(
            text: raw != null ? intVal.toString() : '',
          );
        case SadhanaValueType.decimal:
          final doubleVal = raw is num ? raw.toDouble() : 0.0;
          _values[def.id] = doubleVal;
          _controllers[def.id] = TextEditingController(
            text: raw != null ? doubleVal.toString() : '',
          );
        case SadhanaValueType.time:
          _values[def.id] = raw is String ? raw : '04:00';
        case SadhanaValueType.enumValue:
          _values[def.id] = raw is String
              ? raw
              : (def.allowedValues?.first ?? 'ON_TIME');
      }
    }

    _remarksController.text = existing?.remarks ?? '';
  }

  Future<void> _handleBack(bool isReadOnly) async {
    if (_isSubmitting) return;
    if (!isReadOnly && _isDirty) {
      final discard = await showAppConfirmationDialog(
        context: context,
        title: 'Discard changes?',
        message: 'Your unsaved Sadhana entries for this day will be lost.',
        confirmLabel: 'Discard',
        isDestructive: true,
      );
      if (!discard || !mounted) return;
    }
    if (mounted) context.pop();
  }

  Future<void> _pickTime(SadhanaActivityDefinition def) async {
    final current = _values[def.id] as String? ?? '04:00';
    final parts = current.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.firstOrNull ?? '4') ?? 4,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
    );

    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked == null || !mounted) return;

    setState(() {
      _values[def.id] = AppDateTimeUtils.formatTimeOfDayForApi(picked);
      _isDirty = true;
      _fieldErrors.remove(def.id);
    });
  }

  Future<void> _save(
    List<SadhanaActivityDefinition> definitions,
    SadhanaEntry? existing,
  ) async {
    if (_isSubmitting) return;

    final errors = <String, String>{};
    final inputs = <SadhanaActivityInputDto>[];

    for (final def in definitions) {
      switch (def.valueType) {
        case SadhanaValueType.integer:
          final text = _controllers[def.id]?.text.trim() ?? '';
          if (text.isEmpty) {
            errors[def.id] = 'Enter a value for ${def.name}.';
            continue;
          }
          final parsed = int.tryParse(text);
          if (parsed == null) {
            errors[def.id] = 'Enter a whole number.';
            continue;
          }
          if (def.minValue != null && parsed < def.minValue!) {
            errors[def.id] = 'Must be at least ${def.minValue}.';
            continue;
          }
          if (def.maxValue != null && parsed > def.maxValue!) {
            errors[def.id] = 'Must be at most ${def.maxValue}.';
            continue;
          }
          inputs.add(SadhanaActivityInputDto(activityId: def.id, value: parsed));
        case SadhanaValueType.decimal:
          final text = _controllers[def.id]?.text.trim() ?? '';
          if (text.isEmpty) {
            errors[def.id] = 'Enter a value for ${def.name}.';
            continue;
          }
          final parsed = double.tryParse(text);
          if (parsed == null) {
            errors[def.id] = 'Enter a valid number (e.g. 5 or 4.5).';
            continue;
          }
          if (def.minValue != null && parsed < def.minValue!) {
            errors[def.id] = 'Must be at least ${def.minValue}.';
            continue;
          }
          if (def.maxValue != null && parsed > def.maxValue!) {
            errors[def.id] = 'Must be at most ${def.maxValue}.';
            continue;
          }
          inputs.add(SadhanaActivityInputDto(activityId: def.id, value: parsed));
        case SadhanaValueType.boolean:
        case SadhanaValueType.time:
        case SadhanaValueType.enumValue:
          inputs.add(
            SadhanaActivityInputDto(
              activityId: def.id,
              value: _values[def.id]!,
            ),
          );
      }
    }

    if (errors.isNotEmpty) {
      setState(() {
        _fieldErrors
          ..clear()
          ..addAll(errors);
        _generalError = 'Please review the highlighted fields before saving.';
        _isOfflineError = false;
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _generalError = null;
      _isOfflineError = false;
      _fieldErrors.clear();
    });

    final remarks = _remarksController.text.trim().isEmpty
        ? null
        : _remarksController.text.trim();
    final reason = _correctionReasonController.text.trim().isEmpty
        ? null
        : _correctionReasonController.text.trim();

    final controller = ref.read(sadhanaWeekControllerProvider.notifier);
    final result = existing != null
        ? await controller.correctEntry(
            existing.id,
            SadhanaEntryCorrectRequestDto(
              activities: inputs,
              remarks: remarks,
              correctionReason: reason,
            ),
          )
        : await controller.createEntry(
            SadhanaEntryCreateRequestDto(
              entryDate: widget.entryDate,
              activities: inputs,
              remarks: remarks,
            ),
          );

    if (!mounted) return;

    switch (result) {
      case SadhanaSuccess(:final value):
        setState(() {
          _isSubmitting = false;
          _isDirty = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              existing != null
                  ? 'Entry updated. Score: ${value.calculatedScore.toStringAsFixed(0)}'
                  : 'Entry saved. Score: ${value.calculatedScore.toStringAsFixed(0)}',
            ),
          ),
        );
        context.pop();
      case SadhanaError(:final failure):
        setState(() {
          _isSubmitting = false;
          _generalError = failure.message;
          _isOfflineError = failure.isOffline;
          _fieldErrors.addAll(failure.fieldErrors);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final activitiesAsync = ref.watch(sadhanaActivitiesProvider);
    final weekState = ref.watch(sadhanaWeekControllerProvider);
    final existing = weekState.week?.entryForDate(widget.entryDate);
    final weekLocked = weekState.week?.locked ??
        AppDateTimeUtils.isPastSadhanaLock(DateTime.now().toUtc(), widget.entryDate);
    final isReadOnly = existing != null && weekLocked;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBack(isReadOnly);
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          title: Text(AppDateTimeUtils.formatDayAndShortDate(widget.entryDate)),
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back),
            onPressed: _isSubmitting ? null : () => _handleBack(isReadOnly),
          ),
        ),
        body: SafeArea(
          child: activitiesAsync.when(
            loading: () => const SingleChildScrollView(
              padding: EdgeInsets.all(AppSpacing.md),
              child: AppSkeletonList(
                itemCount: 5,
                itemHeight: 72,
                semanticLabel: 'Loading Sadhana activities',
              ),
            ),
            error: (error, _) => AppErrorState(
              message: 'Could not load Sadhana activities. Please retry.',
              onRetry: () => ref.invalidate(sadhanaActivitiesProvider),
            ),
            data: (definitions) {
              _initFromDefinitions(definitions, existing);
              final deadlineUtc =
                  AppDateTimeUtils.sadhanaLockDeadlineUtc(widget.entryDate);

              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: ResponsiveConstrainedBox(
                  maxWidth: AppBreakpoints.readableFormMaxWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isReadOnly) ...[
                        _LockNoticeBanner(
                          message:
                              'This week is permanently locked (closed ${AppDateTimeUtils.formatDeadlineIst(deadlineUtc)}). You are viewing a read-only record.',
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ] else if (existing == null && weekLocked) ...[
                        const _LockNoticeBanner(
                          message:
                              'Late historical entry: this submission is saved permanently, receives 0 card-filling marks, and counts toward Sadhana consistency.',
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (_generalError != null) ...[
                        _ErrorBanner(
                          message: _generalError!,
                          isOffline: _isOfflineError,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      for (final category in SadhanaCategory.values) ...[
                        _CategorySection(
                          category: category,
                          definitions: definitions
                              .where((d) => d.category == category)
                              .toList(growable: false),
                          values: _values,
                          controllers: _controllers,
                          fieldErrors: _fieldErrors,
                          readOnly: isReadOnly || _isSubmitting,
                          onPickTime: _pickTime,
                          onBooleanChanged: (id, val) => setState(() {
                            _values[id] = val;
                            _isDirty = true;
                          }),
                          onEnumChanged: (id, val) => setState(() {
                            _values[id] = val;
                            _isDirty = true;
                          }),
                          onTextChanged: (id) => setState(() {
                            _isDirty = true;
                            _fieldErrors.remove(id);
                          }),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppTextField(
                                label: 'Remarks (Optional)',
                                controller: _remarksController,
                                readOnly: isReadOnly,
                                enabled: !_isSubmitting,
                                maxLines: 3,
                                minLines: 2,
                                maxLength: 500,
                                hintText: 'Any note about today\'s Sadhana',
                                onChanged: (_) => _isDirty = true,
                              ),
                              if (existing != null && !isReadOnly) ...[
                                const SizedBox(height: AppSpacing.md),
                                AppTextField(
                                  label: 'Correction Reason (Optional)',
                                  controller: _correctionReasonController,
                                  enabled: !_isSubmitting,
                                  maxLines: 2,
                                  maxLength: 500,
                                  hintText: 'Saved in the audit history',
                                  onChanged: (_) => _isDirty = true,
                                ),
                              ],
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'Card-filling marks and all scores are calculated automatically by the server.',
                                style: context.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (!isReadOnly) ...[
                        const SizedBox(height: AppSpacing.lg),
                        AppPrimaryButton(
                          label: existing != null
                              ? 'Save Correction'
                              : 'Submit Sadhana Card',
                          icon: Icons.check,
                          isLoading: _isSubmitting,
                          onPressed: () => _save(definitions, existing),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CategorySection extends StatelessWidget {
  const _CategorySection({
    required this.category,
    required this.definitions,
    required this.values,
    required this.controllers,
    required this.fieldErrors,
    required this.readOnly,
    required this.onPickTime,
    required this.onBooleanChanged,
    required this.onEnumChanged,
    required this.onTextChanged,
  });

  final SadhanaCategory category;
  final List<SadhanaActivityDefinition> definitions;
  final Map<String, Object?> values;
  final Map<String, TextEditingController> controllers;
  final Map<String, String> fieldErrors;
  final bool readOnly;
  final ValueChanged<SadhanaActivityDefinition> onPickTime;
  final void Function(String id, bool value) onBooleanChanged;
  final void Function(String id, String value) onEnumChanged;
  final ValueChanged<String> onTextChanged;

  @override
  Widget build(BuildContext context) {
    if (definitions.isEmpty) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(category.label, style: context.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            for (var i = 0; i < definitions.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.md),
              _buildField(context, definitions[i]),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildField(BuildContext context, SadhanaActivityDefinition def) {
    switch (def.valueType) {
      case SadhanaValueType.time:
        final hhMm = values[def.id] as String? ?? '04:00';
        final parts = hhMm.split(':');
        final tod = TimeOfDay(
          hour: int.tryParse(parts.firstOrNull ?? '4') ?? 4,
          minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
        );
        return InkWell(
          onTap: readOnly ? null : () => onPickTime(def),
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: def.name,
              helperText: def.helperText,
              errorText: fieldErrors[def.id],
              suffixIcon: const Icon(Icons.access_time_outlined),
              constraints: const BoxConstraints(
                minHeight: AppTouchTargets.minSize,
              ),
            ),
            child: Text(
              AppDateTimeUtils.formatTimeOfDayFriendly(tod),
              style: context.textTheme.bodyLarge,
            ),
          ),
        );

      case SadhanaValueType.boolean:
        final current = values[def.id] as bool? ?? false;
        return SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(def.name, style: context.textTheme.bodyLarge),
          subtitle:
              def.helperText != null ? Text(def.helperText!) : null,
          value: current,
          onChanged: readOnly ? null : (val) => onBooleanChanged(def.id, val),
        );

      case SadhanaValueType.integer:
        return AppTextField(
          label: def.unit.shortLabel.isNotEmpty
              ? '${def.name} (${def.unit.shortLabel})'
              : def.name,
          controller: controllers[def.id],
          readOnly: readOnly,
          helperText: def.helperText,
          errorText: fieldErrors[def.id],
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
          ],
          onChanged: (_) => onTextChanged(def.id),
        );

      case SadhanaValueType.decimal:
        return AppTextField(
          label: def.unit.shortLabel.isNotEmpty
              ? '${def.name} (${def.unit.shortLabel})'
              : def.name,
          controller: controllers[def.id],
          readOnly: readOnly,
          helperText: def.helperText,
          errorText: fieldErrors[def.id],
          keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*$')),
          ],
          onChanged: (_) => onTextChanged(def.id),
        );

      case SadhanaValueType.enumValue:
        final current = values[def.id] as String?;
        final allowed = def.allowedValues ?? const <String>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(def.name, style: context.textTheme.labelLarge),
            if (def.helperText != null) ...[
              const SizedBox(height: AppSpacing.xxs),
              Text(def.helperText!, style: context.textTheme.bodySmall),
            ],
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final option in allowed)
                  ChoiceChip(
                    label: Text(_formatEnumOption(option)),
                    selected: current == option,
                    onSelected:
                        readOnly ? null : (_) => onEnumChanged(def.id, option),
                  ),
              ],
            ),
          ],
        );
    }
  }

  String _formatEnumOption(String raw) {
    return switch (raw) {
      'ON_TIME' => 'On Time',
      'LATE' => 'Late',
      'ABSENT' => 'Absent',
      _ => raw,
    };
  }
}

class _LockNoticeBanner extends StatelessWidget {
  const _LockNoticeBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final semanticColors = context.semanticColors;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: semanticColors.warningContainer,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lock_outline,
                size: 20,
                color: semanticColors.onWarningContainer,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  message,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: semanticColors.onWarningContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.message,
    required this.isOffline,
  });

  final String message;
  final bool isOffline;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semanticColors = context.semanticColors;
    final bg = isOffline
        ? semanticColors.warningContainer
        : colorScheme.errorContainer;
    final fg = isOffline
        ? semanticColors.onWarningContainer
        : colorScheme.onErrorContainer;

    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isOffline ? Icons.wifi_off_outlined : Icons.error_outline,
                size: 20,
                color: fg,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  message,
                  style: context.textTheme.bodyMedium?.copyWith(color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
