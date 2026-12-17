import 'package:flutter/material.dart';
import 'package:meal_time/core/theme/app_colors.dart';

/// Shared calm bottom-sheet scaffold matching the minimalist 24px surface design.
class DetailSheetScaffold extends StatelessWidget {
  const DetailSheetScaffold({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.bottomAction,
    required this.children,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final List<Widget> children;
  final Widget? bottomAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final maxHeight = MediaQuery.of(context).size.height * 0.88;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: semantic.border,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleLarge),
                      if (subtitle != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitle!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: semantic.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  trailing!,
                ],
              ],
            ),
          ),
          Divider(color: semantic.border),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
          if (bottomAction != null)
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: semantic.border)),
                ),
                child: bottomAction!,
              ),
            ),
        ],
      ),
    );
  }
}

/// Compact 1px-bordered metric block used inside detail sheets.
class DetailMetricTile extends StatelessWidget {
  const DetailMetricTile({
    super.key,
    required this.label,
    required this.value,
    this.subtitle,
    this.highlightEmerald = false,
  });

  final String label;
  final String value;
  final String? subtitle;
  final bool highlightEmerald;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlightEmerald ? semantic.completedSurface : semantic.subtleFill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlightEmerald ? semantic.completedBorder : semantic.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: highlightEmerald
                  ? semantic.completedForeground
                  : semantic.textSecondary,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: highlightEmerald
                  ? semantic.completedForeground
                  : theme.colorScheme.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: highlightEmerald
                    ? semantic.completedForeground.withValues(alpha: 0.85)
                    : semantic.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Calm labeled section header inside bottom detail sheets.
class DetailSectionLabel extends StatelessWidget {
  const DetailSectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    return Row(
      children: [
        Text(
          text.toUpperCase(),
          style: theme.textTheme.labelSmall?.copyWith(
            color: semantic.textSecondary,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
          ),
        ),
        if (trailing != null) ...[
          const Spacer(),
          trailing!,
        ],
      ],
    );
  }
}

/// Subtle bordered box wrapping structured detail rows or notes.
class DetailSurfaceBox extends StatelessWidget {
  const DetailSurfaceBox({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final radius = BorderRadius.circular(14);
    final box = Container(
      decoration: BoxDecoration(
        color: semantic.subtleFill,
        borderRadius: radius,
        border: Border.all(color: semantic.border),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                borderRadius: radius,
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
      ),
    );
    return box;
  }
}

/// Clean visual indicator of where a BMI falls across clinical reference zones.
class BmiSpectrumBar extends StatelessWidget {
  const BmiSpectrumBar({
    super.key,
    required this.bmi,
    this.heightCm,
  });

  final double bmi;
  final double? heightCm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    const minScale = 14.0;
    const maxScale = 34.0;
    final normalized = bmi <= 0
        ? 0.0
        : ((bmi - minScale) / (maxScale - minScale)).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final markerLeft = (width * normalized - 6).clamp(0.0, width - 12);
            return SizedBox(
              height: 22,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: SizedBox(
                      height: 8,
                      child: Row(
                        children: [
                          // 14.0 -> 18.5 (4.5 / 20 = 22.5%)
                          Expanded(
                            flex: 225,
                            child: Container(
                              color: semantic.warningForeground
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                          // 18.5 -> 25.0 (6.5 / 20 = 32.5%)
                          Expanded(
                            flex: 325,
                            child: Container(color: theme.colorScheme.primary),
                          ),
                          // 25.0 -> 30.0 (5.0 / 20 = 25%)
                          Expanded(
                            flex: 250,
                            child: Container(
                              color: semantic.warningForeground
                                  .withValues(alpha: 0.55),
                            ),
                          ),
                          // 30.0 -> 34.0 (4.0 / 20 = 20%)
                          Expanded(
                            flex: 200,
                            child: Container(
                              color:
                                  theme.colorScheme.error.withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (bmi > 0)
                    Positioned(
                      left: markerLeft,
                      child: Container(
                        width: 12,
                        height: 16,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: theme.colorScheme.onSurface,
                            width: 2.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('<18.5 Under', style: _scaleLabelStyle(theme, semantic)),
            Text('18.5–24.9 Healthy', style: _scaleLabelStyle(theme, semantic)),
            Text('25–29.9', style: _scaleLabelStyle(theme, semantic)),
            Text('30+', style: _scaleLabelStyle(theme, semantic)),
          ],
        ),
      ],
    );
  }

  TextStyle? _scaleLabelStyle(ThemeData theme, AppSemanticColors semantic) {
    return theme.textTheme.labelSmall?.copyWith(
      color: semantic.textSecondary,
      fontSize: 10,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
