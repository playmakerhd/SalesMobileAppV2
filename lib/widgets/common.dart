import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../core/api_exception.dart';
import '../theme/app_theme.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label});
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          if (label != null) ...[
            const SizedBox(height: Gap.md),
            Text(label!, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}

class PulsingSkeleton extends StatefulWidget {
  const PulsingSkeleton({super.key, this.width, this.height, this.borderRadius});
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  @override
  State<PulsingSkeleton> createState() => _PulsingSkeletonState();
}

class _PulsingSkeletonState extends State<PulsingSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.4, end: 0.8).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _animation,
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: widget.borderRadius ?? BorderRadius.circular(4),
        ),
      ),
    );
  }
}

class SkeletonListTile extends StatelessWidget {
  const SkeletonListTile({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: Gap.md, vertical: Gap.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PulsingSkeleton(width: 120, height: 14),
          SizedBox(height: 6),
          PulsingSkeleton(width: 200, height: 12),
        ],
      ),
    );
  }
}

class ModernCard extends StatelessWidget {
  const ModernCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.isGlass = false,
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final bool isGlass;

  @override
  Widget build(BuildContext context) {
    if (isGlass) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: AppTheme.glassDecoration(borderRadius: 16),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: padding ?? const EdgeInsets.all(Gap.md),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: padding ?? const EdgeInsets.all(Gap.md),
          child: child,
        ),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.color,
    this.isGlass = false,
  });
  final String label;
  final String value;
  final IconData icon;
  final Color? color;
  final bool isGlass;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final displayColor = isGlass ? Colors.white.withValues(alpha: 0.9) : (color ?? scheme.primary);

    final valueStyle = isGlass
        ? theme.textTheme.displayMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          )
        : theme.textTheme.displayMedium;

    final labelStyle = isGlass
        ? theme.textTheme.labelLarge?.copyWith(
            color: Colors.white.withValues(alpha: 0.7),
          )
        : theme.textTheme.labelLarge?.copyWith(
            color: scheme.outline,
          );

    return ModernCard(
      isGlass: isGlass,
      padding: const EdgeInsets.all(Gap.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.topLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: valueStyle,
                ),
              ),
            ),
          ),
          const SizedBox(height: Gap.xs),
          Row(
            children: [
              Icon(icon, size: 18, color: displayColor),
              const SizedBox(width: Gap.xs),
              Expanded(
                child: Text(
                  label,
                  style: labelStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message, this.subtitle});
  final IconData icon;
  final String message;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Gap.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: scheme.outline),
            const SizedBox(height: Gap.md),
            Text(message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium),
            if (subtitle != null) ...[
              const SizedBox(height: Gap.xs),
              Text(subtitle!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: scheme.outline)),
            ],
          ],
        ),
      ),
    );
  }
}

void showApiError(BuildContext context, Object error, [StackTrace? stackTrace]) {
  final message = error is ApiException ? error.message : error.toString();
  debugPrint('=== API error ===');
  debugPrint(error is ApiException
      ? 'ApiException(${error.statusCode}): ${error.message}'
      : error.toString());
  if (stackTrace != null) debugPrint(stackTrace.toString());
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: Theme.of(context).colorScheme.error,
    ));
}

void showApiSuccess(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.currentIndex, required this.onTap});
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: currentIndex,
      onDestinationSelected: onTap,
      destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.swap_horiz), label: 'Transaction'),
        NavigationDestination(icon: Icon(Icons.add_circle), label: 'New'),
        NavigationDestination(icon: Icon(Icons.bar_chart_outlined), label: 'Report'),
        NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Setting'),
      ],
    );
  }
}

class TotalsRow extends StatelessWidget {
  const TotalsRow(this.label, this.value, {super.key, this.emphasize = false});
  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final style = emphasize
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }
}

enum HintTone { info, success, warning, error }

class HintBanner extends StatelessWidget {
  const HintBanner({
    super.key,
    required this.message,
    this.title,
    this.tone = HintTone.info,
    this.action,
    this.dense = false,
    this.onTap,
  });
  final String? title;
  final String message;
  final HintTone tone;
  final Widget? action;
  final bool dense;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (Color bg, Color fg, IconData icon) = switch (tone) {
      HintTone.info => (scheme.primaryContainer, scheme.onPrimaryContainer, Icons.lightbulb_outline),
      HintTone.success => (scheme.tertiaryContainer, scheme.onTertiaryContainer, Icons.check_circle_outline),
      HintTone.warning => (scheme.secondaryContainer, scheme.onSecondaryContainer, Icons.warning_amber_rounded),
      HintTone.error => (scheme.errorContainer, scheme.onErrorContainer, Icons.error_outline),
    };
    final textTheme = Theme.of(context).textTheme;
    if (dense) {
      return Semantics(
        button: onTap != null,
        liveRegion: true,
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: 10),
              child: Row(
                children: [
                  Icon(icon, color: fg, size: 18),
                  const SizedBox(width: Gap.sm),
                  Expanded(
                    child: Text(
                      title == null ? message : '$title · $message',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(color: fg, fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (onTap != null) Icon(Icons.arrow_forward_ios, size: 14, color: fg),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Gap.md),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: fg, size: 20),
          const SizedBox(width: Gap.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Text(title!,
                      style: textTheme.titleSmall?.copyWith(color: fg, fontWeight: FontWeight.w700)),
                if (title != null) const SizedBox(height: 2),
                Text(message, style: textTheme.bodyMedium?.copyWith(color: fg)),
                if (action != null) ...[const SizedBox(height: Gap.sm), action!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DocTypeBadge extends StatelessWidget {
  const DocTypeBadge({super.key, required this.isQuote});
  final bool isQuote;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (Color bg, Color fg, IconData icon, String label) = isQuote
        ? (scheme.tertiaryContainer, scheme.onTertiaryContainer, Icons.request_quote_outlined, 'Quotation')
        : (scheme.primaryContainer, scheme.onPrimaryContainer, Icons.receipt_long_outlined, 'Order');
    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 6),
            Text(label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(color: fg, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
