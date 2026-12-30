import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/field_tracking.dart';
import '../services/location_service.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import 'common.dart';

class CustomerAddressOption {
  const CustomerAddressOption({required this.shipToId, required this.label});
  final String shipToId;
  final String label;
}

class CustomerVisitCard extends StatefulWidget {
  const CustomerVisitCard({super.key, required this.customerId, required this.addresses});

  final String customerId;
  final List<CustomerAddressOption> addresses;

  @override
  State<CustomerVisitCard> createState() => _CustomerVisitCardState();
}

class _CustomerVisitCardState extends State<CustomerVisitCard> {
  List<CustomerGeoLocation> _locations = const [];
  List<FieldVisit> _todayVisits = const [];
  FieldVisit? _lastResult;
  bool _loading = true;
  String? _busy;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = context.read<Services>().tracking;
    try {
      final results = await Future.wait([
        api.customerLocations(widget.customerId),
        api.visits(customerId: widget.customerId),
      ]);
      if (!mounted) return;
      setState(() {
        _locations = results[0] as List<CustomerGeoLocation>;
        _todayVisits = results[1] as List<FieldVisit>;
      });
    } catch (e) {
      debugPrint('Customer locations not loaded: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  CustomerGeoLocation? _locationFor(String shipToId) {
    for (final l in _locations) {
      if (l.shipToId == shipToId) return l;
    }
    return null;
  }

  bool get _checkedIn {
    for (final v in _todayVisits) {
      if (v.type == FieldVisitType.checkIn) return true;
      if (v.type == FieldVisitType.checkOut) return false;
    }
    return false;
  }

  Future<void> _run(String label, Future<void> Function() action) async {
    setState(() => _busy = label);
    try {
      await action();
    } on LocationUnavailable catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(e.message),
          action: e.canOpenSettings ? SnackBarAction(label: 'Settings', onPressed: LocationService.openSettings) : null,
        ));
    } catch (e, st) {
      if (mounted) showApiError(context, e, st);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<String?> _pickAddress(String title) async {
    if (widget.addresses.length <= 1) return widget.addresses.isEmpty ? '' : widget.addresses.first.shipToId;
    return showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.sm),
              child: Text(title, style: Theme.of(ctx).textTheme.titleMedium),
            ),
            for (final a in widget.addresses)
              ListTile(
                leading: Icon(_locationFor(a.shipToId) == null ? Icons.add_location_alt_outlined : Icons.location_on),
                title: Text(a.label),
                subtitle: Text(_locationFor(a.shipToId) == null ? 'No location saved' : 'Location saved'),
                onTap: () => Navigator.pop(ctx, a.shipToId),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _visit(FieldVisitType type) => _run(type.label, () async {
        final shipToId = type == FieldVisitType.checkIn ? await _pickAddress('Where are you?') : _lastShipToId();
        if (shipToId == null) return;
        final fix = await LocationService.current();
        if (!mounted) return;
        final visit = await context.read<Services>().tracking.recordVisit(
              type: type,
              customerId: widget.customerId,
              shipToId: shipToId,
              fix: fix,
            );
        if (!mounted || visit == null) return;
        setState(() {
          _lastResult = visit;
          _todayVisits = [visit, ..._todayVisits];
        });
        showApiSuccess(context, type == FieldVisitType.checkIn ? 'Checked in' : 'Checked out');
      });

  String _lastShipToId() {
    for (final v in _todayVisits) {
      if (v.type == FieldVisitType.checkIn) return v.shipToId ?? '';
    }
    return '';
  }

  Future<void> _setLocation() => _run('Saving', () async {
        final shipToId = await _pickAddress('Which address are you at?');
        if (shipToId == null || !mounted) return;
        final existing = _locationFor(shipToId);
        if (existing != null) {
          final replace = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Replace saved location?'),
              content: const Text('The saved pin for this address will move to where you are standing now.'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Replace')),
              ],
            ),
          );
          if (replace != true) return;
        }
        final fix = await LocationService.current();
        if ((fix.accuracyM ?? 0) > 50 && mounted) {
          final keep = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Weak GPS signal'),
              content: Text('This fix is only accurate to about ${fix.accuracyM!.round()} m. Save it anyway?'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Try again later')),
                FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
              ],
            ),
          );
          if (keep != true) return;
        }
        if (!mounted) return;
        final saved = await context.read<Services>().tracking.saveCustomerLocation(
              customerId: widget.customerId,
              shipToId: shipToId,
              fix: fix,
            );
        if (!mounted || saved == null) return;
        setState(() => _locations = [..._locations.where((l) => l.shipToId != shipToId), saved]);
        showApiSuccess(context, 'Customer location saved');
      });

  Future<void> _directions() async {
    final shipToId = await _pickAddress('Directions to');
    if (shipToId == null) return;
    final location = _locationFor(shipToId);
    if (location == null) {
      if (mounted) showApiSuccess(context, 'No location saved for this address yet');
      return;
    }
    final uri = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${location.latitude},${location.longitude}');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      showApiSuccess(context, 'No maps app available');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final saved = widget.addresses.where((a) => _locationFor(a.shipToId) != null).length;
    final result = _lastResult;
    final checkedIn = _checkedIn;
    final lastVisit = _todayVisits.isEmpty ? null : _todayVisits.first;

    return ModernCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.pin_drop_outlined, color: scheme.primary),
              const SizedBox(width: Gap.sm),
              Expanded(child: Text('Visit', style: theme.textTheme.titleMedium)),
              if (_loading)
                const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              else
                Text(
                  saved == 0 ? 'No location saved' : '$saved of ${widget.addresses.length} located',
                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.outline),
                ),
            ],
          ),
          if (lastVisit != null && lastVisit.capturedDate != null) ...[
            const SizedBox(height: Gap.xs),
            Text(
              '${lastVisit.type?.label ?? 'Visit'} at ${DateFormat('h:mm a').format(lastVisit.capturedDate!)}'
              '${lastVisit.employeeName != null ? ' by ${lastVisit.employeeName}' : ''}',
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.outline),
            ),
          ],
          if (result != null && result.distanceFromCustomerM != null) ...[
            const SizedBox(height: Gap.sm),
            _DistanceBanner(visit: result),
          ],
          const SizedBox(height: Gap.md),
          Wrap(
            spacing: Gap.sm,
            runSpacing: Gap.sm,
            children: [
              FilledButton.icon(
                onPressed: _busy != null ? null : () => _visit(checkedIn ? FieldVisitType.checkOut : FieldVisitType.checkIn),
                icon: _busy == FieldVisitType.checkIn.label || _busy == FieldVisitType.checkOut.label
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : Icon(checkedIn ? Icons.logout : Icons.login),
                label: Text(checkedIn ? 'Check out' : 'Check in'),
              ),
              OutlinedButton.icon(
                onPressed: _busy != null ? null : _setLocation,
                icon: _busy == 'Saving'
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.add_location_alt_outlined),
                label: const Text('Set location here'),
              ),
              if (_locations.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: _busy != null ? null : _directions,
                  icon: const Icon(Icons.directions_outlined),
                  label: const Text('Directions'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DistanceBanner extends StatelessWidget {
  const _DistanceBanner({required this.visit});
  final FieldVisit visit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final inside = visit.isWithinGeofence ?? true;
    final distance = LocationService.describeDistance(visit.distanceFromCustomerM!);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: Gap.sm),
      decoration: BoxDecoration(
        color: inside ? scheme.secondaryContainer : scheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(inside ? Icons.check_circle_outline : Icons.warning_amber_rounded,
              size: 18, color: inside ? scheme.onSecondaryContainer : scheme.onErrorContainer),
          const SizedBox(width: Gap.sm),
          Expanded(
            child: Text(
              inside ? 'At the customer ($distance from the saved pin)' : '$distance from the customer\'s saved location',
              style: TextStyle(color: inside ? scheme.onSecondaryContainer : scheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}
