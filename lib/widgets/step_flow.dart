import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

class StepHeader extends StatelessWidget {
  const StepHeader({
    super.key,
    required this.labels,
    required this.current,
    required this.isDone,
    required this.canOpen,
    required this.onTap,
  });
  final List<String> labels;
  final int current;
  final bool Function(int) isDone;
  final bool Function(int) canOpen;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final children = <Widget>[];
    for (var step = 0; step < labels.length; step++) {
      final done = isDone(step);
      final active = step == current;
      final enabled = canOpen(step) && !active;
      final color = active || done ? scheme.primary : scheme.outline;
      if (step > 0) {
        children.add(Expanded(
          child: Container(
            height: 2,
            margin: const EdgeInsets.only(bottom: 18),
            color: step <= current ? scheme.primary : scheme.outlineVariant,
          ),
        ));
      }
      children.add(Semantics(
        button: enabled,
        selected: active,
        label: 'Step ${step + 1}, ${labels[step]}${done ? ', done' : ''}',
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: enabled ? () => onTap(step) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active || done ? scheme.primary : Colors.transparent,
                    border: Border.all(color: color, width: 2),
                  ),
                  child: done && !active
                      ? Icon(Icons.check, size: 16, color: scheme.onPrimary)
                      : Text('${step + 1}',
                          style: textTheme.labelLarge?.copyWith(
                            color: active ? scheme.onPrimary : color,
                            fontWeight: FontWeight.w700,
                          )),
                ),
                const SizedBox(height: 4),
                Text(labels[step],
                    style: textTheme.labelSmall?.copyWith(
                      color: active ? scheme.primary : scheme.onSurfaceVariant,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    )),
              ],
            ),
          ),
        ),
      ));
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.sm),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: children),
    );
  }
}

class StepBar extends StatelessWidget {
  const StepBar({
    super.key,
    required this.blocker,
    required this.continueLabel,
    required this.showBack,
    required this.busy,
    required this.isFinal,
    required this.onBack,
    required this.onContinue,
    this.fixLabel,
    this.onFix,
  });
  final String? fixLabel;
  final VoidCallback? onFix;
  final String? blocker;
  final String continueLabel;
  final bool showBack;
  final bool busy;
  final bool isFinal;
  final VoidCallback onBack;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final canFix = blocker != null && onFix != null;
    return Material(
      elevation: 8,
      color: scheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, Gap.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                child: blocker == null
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(bottom: Gap.sm),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.info_outline, size: 18, color: scheme.primary),
                            const SizedBox(width: Gap.sm),
                            Expanded(
                              child: Text(blocker!,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(color: scheme.onSurfaceVariant)),
                            ),
                          ],
                        ),
                      ),
              ),
              Row(
                children: [
                  if (showBack) ...[
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                      onPressed: busy ? null : onBack,
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Back'),
                    ),
                    const SizedBox(width: Gap.sm),
                  ],
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                      onPressed: busy ? null : (canFix ? onFix : (blocker != null ? null : onContinue)),
                      icon: busy
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : Icon(canFix ? Icons.warehouse_outlined : (isFinal ? Icons.check : Icons.arrow_forward)),
                      label: Text(canFix ? fixLabel ?? continueLabel : continueLabel),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ChoiceCard extends StatelessWidget {
  const ChoiceCard({
    super.key,
    required this.selected,
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });
  final bool selected;
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? scheme.primaryContainer.withValues(alpha: 0.6) : scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? scheme.primary : scheme.outlineVariant, width: selected ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.all(Gap.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: selected ? scheme.primary : scheme.onSurfaceVariant),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(description,
                          style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                const SizedBox(width: Gap.sm),
                Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: selected ? scheme.primary : scheme.outline),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
