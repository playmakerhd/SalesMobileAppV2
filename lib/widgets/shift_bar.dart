import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/location_service.dart';
import '../services/shift_tracker.dart';
import 'common.dart';

class ShiftBar extends StatelessWidget {
  const ShiftBar({super.key});

  Future<bool> _confirmDisclosure(BuildContext context, ShiftTracker tracker) async {
    if (await tracker.disclosureAccepted()) return true;
    if (!context.mounted) return false;
    final accepted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.location_on_outlined),
        title: const Text('Shift tracking uses your location'),
        content: const Text(
          'While you are on shift, Power Sales Hub collects your location, even when the app is closed or the screen is off, '
          'so your manager can see your route and customer visits.\n\n'
          'Tracking starts only when you tap Start shift and stops when you end your shift. '
          'A notification stays visible the whole time.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not now')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('I understand')),
        ],
      ),
    );
    if (accepted == true) await tracker.acceptDisclosure();
    return accepted == true;
  }

  Future<void> _toggle(BuildContext context, ShiftTracker tracker) async {
    try {
      if (tracker.onShift) {
        final end = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('End shift?'),
            content: const Text('Your route stops being recorded.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('End shift')),
            ],
          ),
        );
        if (end != true) return;
        await tracker.stop();
        if (context.mounted) showApiSuccess(context, 'Shift ended');
      } else {
        if (!await _confirmDisclosure(context, tracker)) return;
        await tracker.start();
        if (context.mounted) showApiSuccess(context, 'Shift started. Your route is being recorded.');
      }
    } on LocationUnavailable catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(e.message),
          action: e.canOpenSettings ? SnackBarAction(label: 'Settings', onPressed: LocationService.openSettings) : null,
        ));
    } catch (e, st) {
      if (context.mounted) showApiError(context, e, st);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tracker = context.watch<ShiftTracker>();
    final scheme = Theme.of(context).colorScheme;
    final on = tracker.onShift;
    final started = tracker.shiftStartedAt;
    final subtitle = on
        ? [
            if (started != null) 'Since ${DateFormat('h:mm a').format(started.toLocal())}',
            if (tracker.pendingCount > 0) '${tracker.pendingCount} waiting to send',
          ].join(' · ')
        : 'Start your shift to record visits and route';

    return Material(
      color: on ? scheme.primaryContainer : scheme.surfaceContainerHighest,
      child: SafeArea(
        top: false,
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
          child: Row(
            children: [
              Icon(on ? Icons.my_location : Icons.location_off_outlined,
                  size: 20, color: on ? scheme.onPrimaryContainer : scheme.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(on ? 'On shift' : 'Off shift',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: on ? scheme.onPrimaryContainer : scheme.onSurface, fontWeight: FontWeight.w600)),
                    if (subtitle.isNotEmpty)
                      Text(subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: on ? scheme.onPrimaryContainer : scheme.onSurfaceVariant)),
                  ],
                ),
              ),
              if (tracker.busy)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                )
              else
                TextButton(
                  onPressed: () => _toggle(context, tracker),
                  child: Text(on ? 'End shift' : 'Start shift'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
