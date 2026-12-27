import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_tokens.dart';
import '../../core/theme/app_theme.dart';

/// Accessible loading placeholder with subtle shimmer animation.
///
/// Automatically disables shimmer movement when the user enables
/// system "reduce motion".
class AppLoadingSkeleton extends StatefulWidget {
  const AppLoadingSkeleton({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.borderRadius = AppRadius.card,
    this.semanticLabel,
  });

  final double width;
  final double height;
  final double borderRadius;
  final String? semanticLabel;

  @override
  State<AppLoadingSkeleton> createState() => _AppLoadingSkeletonState();
}

class _AppLoadingSkeletonState extends State<AppLoadingSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppDurations.shimmer,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final semanticColors = context.semanticColors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final box = reduceMotion
        ? DecoratedBox(
            decoration: BoxDecoration(
              color: semanticColors.skeletonBase,
              borderRadius: BorderRadius.circular(widget.borderRadius),
            ),
            child: SizedBox(width: widget.width, height: widget.height),
          )
        : AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final color = Color.lerp(
                semanticColors.skeletonBase,
                semanticColors.skeletonHighlight,
                _controller.value,
              );
              return DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                ),
                child: SizedBox(width: widget.width, height: widget.height),
              );
            },
          );

    if (widget.semanticLabel == null) {
      return ExcludeSemantics(child: box);
    }
    return Semantics(
      label: widget.semanticLabel,
      child: ExcludeSemantics(child: box),
    );
  }
}

/// Reusable vertical list of card-shaped loading skeletons.
class AppSkeletonList extends StatelessWidget {
  const AppSkeletonList({
    super.key,
    this.itemCount = 5,
    this.itemHeight = 84,
    this.semanticLabel = 'Loading items',
  });

  final int itemCount;
  final double itemHeight;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      liveRegion: true,
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (_, _) => AppLoadingSkeleton(
          height: itemHeight,
          borderRadius: AppRadius.card,
        ),
      ),
    );
  }
}
