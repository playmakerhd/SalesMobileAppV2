import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../models/field_tracking.dart';
import '../services/field_tracking_service.dart';
import '../services/location_service.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

const _defaultCenter = LatLng(6.5244, 3.3792);
final _time = DateFormat('h:mm a');

class FieldTrackingScreen extends StatelessWidget {
  const FieldTrackingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Field tracking'),
          bottom: const TabBar(tabs: [Tab(text: 'Live'), Tab(text: 'Route'), Tab(text: 'Customers')]),
        ),
        body: const TabBarView(
          physics: NeverScrollableScrollPhysics(),
          children: [_LiveTab(), _RouteTab(), _CustomersTab()],
        ),
      ),
    );
  }
}

class _TrackingMap extends StatelessWidget {
  const _TrackingMap({required this.controller, required this.layers, this.height = 320});

  final MapController controller;
  final List<Widget> layers;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: FlutterMap(
        mapController: controller,
        options: const MapOptions(initialCenter: _defaultCenter, initialZoom: 11, maxZoom: 19),
        children: [
          TileLayer(
            urlTemplate: FieldTrackingService.tileUrlTemplate(),
            userAgentPackageName: 'com.powersoft.sales_mobile_app_v2',
            maxZoom: 19,
          ),
          ...layers,
          const SimpleAttributionWidget(source: Text('© OpenStreetMap contributors')),
        ],
      ),
    );
  }
}

void _fit(MapController controller, List<LatLng> points) {
  if (points.isEmpty) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    try {
      if (points.length == 1) {
        controller.move(points.first, 15);
      } else {
        controller.fitCamera(CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(points),
          padding: const EdgeInsets.all(40),
          maxZoom: 17,
        ));
      }
    } catch (_) {}
  });
}

class _Pin extends StatelessWidget {
  const _Pin({required this.color, required this.icon, this.label});

  final Color color;
  final IconData icon;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 2)],
            ),
            child: Text(label!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
          ),
        Icon(icon, color: color, size: 30),
      ],
    );
  }
}

class _LiveTab extends StatefulWidget {
  const _LiveTab();

  @override
  State<_LiveTab> createState() => _LiveTabState();
}

class _LiveTabState extends State<_LiveTab> with AutomaticKeepAliveClientMixin {
  final _map = MapController();
  Timer? _timer;
  List<LiveRep> _reps = const [];
  bool _loading = true;
  bool _fitted = false;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final reps = await context.read<Services>().tracking.live();
      if (!mounted) return;
      setState(() {
        _reps = reps;
        _error = null;
      });
      if (!_fitted) {
        _fitted = true;
        _fit(_map, reps.where((r) => r.hasPosition).map((r) => LatLng(r.latitude!, r.longitude!)).toList());
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final scheme = Theme.of(context).colorScheme;
    final located = _reps.where((r) => r.hasPosition).toList();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        children: [
          _TrackingMap(
            controller: _map,
            layers: [
              MarkerLayer(
                markers: [
                  for (final r in located)
                    Marker(
                      point: LatLng(r.latitude!, r.longitude!),
                      width: 120,
                      height: 56,
                      alignment: Alignment.topCenter,
                      child: _Pin(
                        color: r.signalLost ? scheme.error : scheme.primary,
                        icon: Icons.person_pin_circle,
                        label: r.employeeName,
                      ),
                    ),
                ],
              ),
            ],
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(padding: const EdgeInsets.all(Gap.md), child: Text(_error!, style: TextStyle(color: scheme.error))),
          if (!_loading && _reps.isEmpty)
            const Padding(
              padding: EdgeInsets.all(Gap.lg),
              child: EmptyState(icon: Icons.location_off_outlined, message: 'Nobody is on shift', subtitle: 'Reps appear here when they start a shift.'),
            ),
          for (final r in _reps)
            ListTile(
              leading: CircleAvatar(
                backgroundColor: r.signalLost ? scheme.errorContainer : scheme.primaryContainer,
                child: Icon(r.signalLost ? Icons.signal_wifi_off : Icons.person,
                    color: r.signalLost ? scheme.onErrorContainer : scheme.onPrimaryContainer),
              ),
              title: Text(r.employeeName),
              subtitle: Text([
                if (r.currentCustomerName != null) 'At ${r.currentCustomerName}',
                if (r.lastSeenDate != null) 'Seen ${_time.format(r.lastSeenDate!)}' else 'No location yet',
                if (r.signalLost) 'Signal lost',
                if (r.batteryPct != null) 'Battery ${r.batteryPct}%',
              ].join(' · ')),
              onTap: r.hasPosition ? () => _map.move(LatLng(r.latitude!, r.longitude!), 16) : null,
            ),
        ],
      ),
    );
  }
}

class _RouteTab extends StatefulWidget {
  const _RouteTab();

  @override
  State<_RouteTab> createState() => _RouteTabState();
}

class _RouteTabState extends State<_RouteTab> with AutomaticKeepAliveClientMixin {
  final _map = MapController();
  List<FieldRep> _reps = const [];
  String? _employeeId;
  DateTime _date = DateTime.now();
  FieldRoute? _route;
  bool _loading = false;
  double _position = 1;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadReps();
  }

  Future<void> _loadReps() async {
    try {
      final reps = await context.read<Services>().tracking.reps();
      if (!mounted) return;
      setState(() {
        _reps = reps;
        _employeeId ??= reps.isEmpty ? null : reps.first.employeeId;
      });
      if (_employeeId != null) await _loadRoute();
    } catch (e, st) {
      if (mounted) showApiError(context, e, st);
    }
  }

  Future<void> _loadRoute() async {
    final employeeId = _employeeId;
    if (employeeId == null) return;
    setState(() => _loading = true);
    try {
      final route = await context.read<Services>().tracking.route(employeeId: employeeId, date: _date);
      if (!mounted) return;
      setState(() {
        _route = route;
        _position = 1;
      });
      _fit(_map, [
        ...route.points.map((p) => LatLng(p.latitude, p.longitude)),
        ...route.visits.map((v) => LatLng(v.latitude, v.longitude)),
      ]);
    } catch (e, st) {
      if (mounted) showApiError(context, e, st);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 90)),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() => _date = picked);
    await _loadRoute();
  }

  LatLng? _playbackPoint(List<RoutePoint> points) {
    if (points.isEmpty) return null;
    final first = points.first.capturedDate;
    final last = points.last.capturedDate;
    if (first == null || last == null || points.length == 1) return LatLng(points.last.latitude, points.last.longitude);
    final target = first.add(Duration(milliseconds: (last.difference(first).inMilliseconds * _position).round()));
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1];
      final b = points[i];
      if (b.capturedDate == null || a.capturedDate == null) continue;
      if (!target.isAfter(b.capturedDate!)) {
        final span = b.capturedDate!.difference(a.capturedDate!).inMilliseconds;
        final t = span == 0 ? 1.0 : target.difference(a.capturedDate!).inMilliseconds / span;
        return LatLng(a.latitude + (b.latitude - a.latitude) * t, a.longitude + (b.longitude - a.longitude) * t);
      }
    }
    return LatLng(points.last.latitude, points.last.longitude);
  }

  DateTime? _playbackTime(List<RoutePoint> points) {
    if (points.length < 2 || points.first.capturedDate == null || points.last.capturedDate == null) return null;
    final first = points.first.capturedDate!;
    return first.add(Duration(milliseconds: (points.last.capturedDate!.difference(first).inMilliseconds * _position).round()));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final scheme = Theme.of(context).colorScheme;
    final route = _route;
    final points = route?.points ?? const <RoutePoint>[];
    final cursor = _playbackPoint(points);
    final cursorTime = _playbackTime(points);

    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, Gap.sm),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _employeeId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Rep', isDense: true),
                  items: [for (final r in _reps) DropdownMenuItem(value: r.employeeId, child: Text(r.employeeName))],
                  onChanged: (v) {
                    setState(() => _employeeId = v);
                    _loadRoute();
                  },
                ),
              ),
              const SizedBox(width: Gap.sm),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today, size: 16),
                label: Text(DateFormat('d MMM').format(_date)),
              ),
            ],
          ),
        ),
        _TrackingMap(
          controller: _map,
          height: 340,
          layers: [
            if (points.length > 1)
              PolylineLayer(polylines: [
                Polyline(
                  points: [for (final p in points) LatLng(p.latitude, p.longitude)],
                  strokeWidth: 4,
                  color: scheme.primary,
                ),
              ]),
            MarkerLayer(markers: [
              for (final s in route?.stops ?? const <RouteStop>[])
                Marker(
                  point: LatLng(s.latitude, s.longitude),
                  width: 28,
                  height: 28,
                  child: Icon(Icons.pause_circle_filled, color: scheme.tertiary, size: 26),
                ),
              for (final v in route?.visits ?? const <FieldVisit>[])
                Marker(
                  point: LatLng(v.latitude, v.longitude),
                  width: 24,
                  height: 24,
                  child: Icon(Icons.circle, size: 14, color: (v.isWithinGeofence ?? true) ? scheme.secondary : scheme.error),
                ),
              if (cursor != null)
                Marker(
                  point: cursor,
                  width: 32,
                  height: 32,
                  child: Icon(Icons.navigation, color: scheme.primary, size: 30),
                ),
            ]),
          ],
        ),
        if (_loading) const LinearProgressIndicator(),
        if (route != null) ...[
          if (points.length > 1)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.md),
              child: Row(
                children: [
                  Text(cursorTime == null ? '' : _time.format(cursorTime)),
                  Expanded(child: Slider(value: _position, onChanged: (v) => setState(() => _position = v))),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: Gap.sm),
            child: Wrap(
              spacing: Gap.md,
              runSpacing: Gap.sm,
              children: [
                _Fact(label: 'Distance', value: LocationService.describeDistance(route.totalDistanceM)),
                _Fact(label: 'Stops', value: '${route.stops.length}'),
                _Fact(label: 'Visits', value: '${route.visits.length}'),
                if (route.firstPingDate != null && route.lastPingDate != null)
                  _Fact(label: 'Active', value: '${_time.format(route.firstPingDate!)} – ${_time.format(route.lastPingDate!)}'),
              ],
            ),
          ),
          if (route.pingCount == 0 && route.visits.isEmpty)
            const Padding(
              padding: EdgeInsets.all(Gap.lg),
              child: EmptyState(icon: Icons.route_outlined, message: 'No route for this day', subtitle: 'Pick another rep or date.'),
            ),
          for (final entry in _timeline(route))
            ListTile(
              dense: true,
              leading: Icon(entry.icon, color: entry.warning ? scheme.error : scheme.primary),
              title: Text(entry.title),
              subtitle: entry.subtitle == null ? null : Text(entry.subtitle!),
              trailing: Text(entry.time == null ? '' : _time.format(entry.time!)),
              onTap: entry.point == null ? null : () => _map.move(entry.point!, 17),
            ),
        ],
      ],
    );
  }

  List<_TimelineEntry> _timeline(FieldRoute route) {
    final entries = <_TimelineEntry>[
      for (final s in route.stops)
        _TimelineEntry(
          time: s.arrivedDate,
          icon: Icons.pause_circle_outline,
          title: s.customerName == null ? 'Stopped ${s.durationMinutes} min' : 'Stopped at ${s.customerName}',
          subtitle: '${s.durationMinutes} min',
          point: LatLng(s.latitude, s.longitude),
        ),
      for (final v in route.visits)
        _TimelineEntry(
          time: v.capturedDate,
          icon: switch (v.type) {
            FieldVisitType.order || FieldVisitType.quote => Icons.receipt_long_outlined,
            FieldVisitType.payment => Icons.payments_outlined,
            FieldVisitType.geofenceEnter || FieldVisitType.geofenceExit => Icons.fence,
            _ => Icons.how_to_reg_outlined,
          },
          title: '${v.type?.label ?? 'Visit'} · ${v.customerName ?? v.customerId}',
          subtitle: [
            if (v.documentNumber != null) v.documentNumber!,
            if (v.distanceFromCustomerM != null) '${LocationService.describeDistance(v.distanceFromCustomerM!)} from pin',
            if (v.dwellSeconds != null) '${(v.dwellSeconds! / 60).round()} min on site',
            if (v.isMockLocation) 'Mock location',
          ].join(' · '),
          warning: v.isWithinGeofence == false || v.isMockLocation,
          point: LatLng(v.latitude, v.longitude),
        ),
    ];
    entries.sort((a, b) => (a.time ?? DateTime(0)).compareTo(b.time ?? DateTime(0)));
    return entries;
  }
}

class _TimelineEntry {
  const _TimelineEntry({this.time, required this.icon, required this.title, this.subtitle, this.warning = false, this.point});

  final DateTime? time;
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool warning;
  final LatLng? point;
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.outline)),
        Text(value, style: theme.textTheme.titleSmall),
      ],
    );
  }
}

class _CustomersTab extends StatefulWidget {
  const _CustomersTab();

  @override
  State<_CustomersTab> createState() => _CustomersTabState();
}

class _CustomersTabState extends State<_CustomersTab> with AutomaticKeepAliveClientMixin {
  final _map = MapController();
  List<CustomerGeoLocation> _locations = const [];
  bool _loading = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final locations = await context.read<Services>().tracking.customerMap();
      if (!mounted) return;
      locations.sort((a, b) => (b.daysSinceLastVisit ?? 9999).compareTo(a.daysSinceLastVisit ?? 9999));
      setState(() => _locations = locations);
      _fit(_map, locations.map((l) => LatLng(l.latitude, l.longitude)).toList());
    } catch (e, st) {
      if (mounted) showApiError(context, e, st);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Color _colorFor(CustomerGeoLocation l, ColorScheme scheme) {
    final days = l.daysSinceLastVisit;
    if (days == null || days > 30) return scheme.error;
    if (days > 7) return Colors.orange.shade700;
    return Colors.green.shade700;
  }

  String _visitText(CustomerGeoLocation l) {
    final days = l.daysSinceLastVisit;
    if (days == null) return 'Never visited';
    if (days == 0) return 'Visited today';
    if (days == 1) return 'Visited yesterday';
    return 'Visited $days days ago';
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final scheme = Theme.of(context).colorScheme;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        children: [
          _TrackingMap(
            controller: _map,
            layers: [
              CircleLayer(circles: [
                for (final l in _locations)
                  CircleMarker(
                    point: LatLng(l.latitude, l.longitude),
                    radius: l.geofenceRadiusM.toDouble(),
                    useRadiusInMeter: true,
                    color: _colorFor(l, scheme).withValues(alpha: 0.12),
                    borderColor: _colorFor(l, scheme),
                    borderStrokeWidth: 1,
                  ),
              ]),
              MarkerLayer(markers: [
                for (final l in _locations)
                  Marker(
                    point: LatLng(l.latitude, l.longitude),
                    width: 30,
                    height: 30,
                    alignment: Alignment.topCenter,
                    child: Icon(Icons.location_on, color: _colorFor(l, scheme), size: 30),
                  ),
              ]),
            ],
          ),
          if (_loading) const LinearProgressIndicator(),
          const Padding(
            padding: EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, 0),
            child: Wrap(
              spacing: Gap.md,
              children: [
                _Legend(color: Colors.green, label: 'Last 7 days'),
                _Legend(color: Colors.orange, label: '8–30 days'),
                _Legend(color: Colors.red, label: 'Over 30 days or never'),
              ],
            ),
          ),
          if (!_loading && _locations.isEmpty)
            const Padding(
              padding: EdgeInsets.all(Gap.lg),
              child: EmptyState(
                icon: Icons.add_location_alt_outlined,
                message: 'No customer locations yet',
                subtitle: 'Reps save locations from a customer\'s page with "Set location here".',
              ),
            ),
          for (final l in _locations)
            ListTile(
              leading: Icon(Icons.location_on, color: _colorFor(l, scheme)),
              title: Text(l.customerName ?? l.customerId),
              subtitle: Text([
                if (!l.isMainAddress) l.shipToName ?? l.shipToId,
                _visitText(l),
              ].join(' · ')),
              onTap: () => _map.move(LatLng(l.latitude, l.longitude), 16),
            ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 10, color: color),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
