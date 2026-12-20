import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_tokens.dart';
import '../../core/theme/app_theme.dart';
import '../models/decision_request.dart';
import 'app_button.dart';
import 'app_text_field.dart';

/// Shows a reusable modal bottom sheet for submitting a `DecisionRequest`
/// (`APPROVE` or `REJECT`). Enforces mandatory reason (`minLength: 3`,
/// `maxLength: 500`) whenever [action] is [DecisionAction.reject].
///
/// Returns a validated [DecisionRequestDto] or `null` if cancelled.
Future<DecisionRequestDto?> showAppDecisionSheet({
  required BuildContext context,
  required DecisionAction action,
  required String title,
  required String subtitle,
  String? confirmLabel,
  String reasonHint = 'Provide a clear reason (minimum 3 characters)',
}) {
  return showModalBottomSheet<DecisionRequestDto>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _AppDecisionSheet(
      action: action,
      title: title,
      subtitle: subtitle,
      confirmLabel: confirmLabel,
      reasonHint: reasonHint,
    ),
  );
}

class _AppDecisionSheet extends StatefulWidget {
  const _AppDecisionSheet({
    required this.action,
    required this.title,
    required this.subtitle,
    this.confirmLabel,
    required this.reasonHint,
  });

  final DecisionAction action;
  final String title;
  final String subtitle;
  final String? confirmLabel;
  final String reasonHint;

  @override
  State<_AppDecisionSheet> createState() => _AppDecisionSheetState();
}

class _AppDecisionSheetState extends State<_AppDecisionSheet> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();

  bool get _isReject => widget.action == DecisionAction.reject;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final trimmed = _reasonController.text.trim();
    Navigator.of(context).pop(
      DecisionRequestDto(
        decision: widget.action,
        reason: trimmed.isEmpty ? null : trimmed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.title, style: textTheme.titleLarge),
              const SizedBox(height: AppSpacing.xs),
              Text(
                widget.subtitle,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: _isReject ? 'Rejection Reason' : 'Note (Optional)',
                isRequired: _isReject,
                controller: _reasonController,
                hintText: _isReject
                    ? widget.reasonHint
                    : 'Optional note recorded with this approval',
                maxLength: 500,
                maxLines: 3,
                minLines: 2,
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (_isReject && trimmed.length < 3) {
                    return 'A rejection reason of at least 3 characters is required.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              AppPrimaryButton(
                label: widget.confirmLabel ??
                    (_isReject ? 'Confirm Reject' : 'Confirm Approve'),
                icon: _isReject
                    ? Icons.cancel_outlined
                    : Icons.check_circle_outline,
                isDestructive: _isReject,
                onPressed: _submit,
              ),
              const SizedBox(height: AppSpacing.xs),
              AppSecondaryButton(
                label: 'Cancel',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
