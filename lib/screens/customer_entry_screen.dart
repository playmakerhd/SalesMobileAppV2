import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/debouncer.dart';
import '../models/customer.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'customer_detail_screen.dart';
import 'new_customer_screen.dart';
import 'new_sales_screen.dart';

class CustomerEntryScreen extends StatefulWidget {
  const CustomerEntryScreen({super.key, this.onSelect});

  final ValueChanged<Customer>? onSelect;

  @override
  State<CustomerEntryScreen> createState() => _CustomerEntryScreenState();
}

class _CustomerEntryScreenState extends State<CustomerEntryScreen> {
  final _searchCtrl = TextEditingController();
  final _debouncer = Debouncer();
  List<Customer> _results = [];
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load('');
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _debouncer.dispose();
    super.dispose();
  }

  Future<void> _load(String term) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await context.read<Services>().customers.search(term);
      if (!mounted) return;
      setState(() => _results = results);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onSearchChanged(String value) {
    _debouncer.run(() => _load(value));
  }

  void _openCustomer(Customer c) {
    HapticFeedback.lightImpact();
    if (widget.onSelect != null) {
      widget.onSelect!(c);
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CustomerDetailScreen(customer: c)),
    );
  }

  Future<void> _createNewCustomer() async {
    HapticFeedback.lightImpact();
    final customer = await Navigator.of(context).push<Customer>(
      MaterialPageRoute(builder: (_) => const NewCustomerScreen()),
    );
    if (customer == null || !mounted) return;
    if (widget.onSelect != null) {
      widget.onSelect!(customer);
      Navigator.of(context).pop();
      return;
    }
    _searchCtrl.text = customer.customerId ?? '';
    _load(_searchCtrl.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Entry'),
        actions: [
          if (widget.onSelect == null)
            IconButton(
              tooltip: 'New customer',
              icon: const Icon(Icons.person_add_alt),
              onPressed: _createNewCustomer,
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(Gap.md),
            child: Column(
              children: [
                TextField(
                  controller: _searchCtrl,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: 'Search Customer No, Name, Phone or City',
                    suffixIcon: _searchCtrl.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _searchCtrl.clear();
                              _load('');
                            },
                          ),
                  ),
                ),
                const SizedBox(height: Gap.sm),
                LayoutBuilder(builder: (context, constraints) {
                  final narrow = constraints.maxWidth < 360;
                  final buttons = [
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _load(_searchCtrl.text),
                        child: const Text('Search'),
                      ),
                    ),
                    const SizedBox(width: Gap.sm),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          _load('');
                        },
                        child: const Text('Clear'),
                      ),
                    ),
                  ];
                  return narrow
                      ? Column(children: [Row(children: buttons)])
                      : Row(children: buttons);
                }),
              ],
            ),
          ),
          Expanded(child: _buildList()),
        ],
      ),
      floatingActionButton: widget.onSelect != null
          ? FloatingActionButton.extended(
              onPressed: _createNewCustomer,
              icon: const Icon(Icons.person_add_alt),
              label: const Text('New Customer'),
            )
          : FloatingActionButton.extended(
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NewSalesScreen()),
                );
              },
              icon: const Icon(Icons.flash_on),
              label: const Text('Fast Order'),
            ),
    );
  }

  Widget _buildList() {
    if (_loading && _results.isEmpty) {
      return ListView.builder(
        itemCount: 6,
        itemBuilder: (_, _) => const SkeletonListTile(),
      );
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: Gap.md),
            const Text('Could not load customers', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: Gap.sm),
            OutlinedButton(onPressed: () => _load(_searchCtrl.text), child: const Text('Retry')),
          ],
        ),
      );
    }
    if (_results.isEmpty) {
      return const EmptyState(
        icon: Icons.people_outline,
        message: 'No customers found',
        subtitle: 'Try a different name, phone, or city',
      );
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return RefreshIndicator(
      onRefresh: () => _load(_searchCtrl.text),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _results.length,
        padding: const EdgeInsets.symmetric(horizontal: Gap.md),
        itemBuilder: (context, index) {
          final c = _results[index];
          final String initial = (c.name?.isNotEmpty ?? false) ? c.name![0].toUpperCase() : '?';

          final phone = c.telephone;
          final city = c.city;

          return Padding(
            padding: const EdgeInsets.only(bottom: Gap.sm),
            child: ModernCard(
              padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: Gap.md),
              onTap: () => _openCustomer(c),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: scheme.primaryContainer,
                    foregroundColor: scheme.primary,
                    radius: 24,
                    child: Text(
                      initial,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                  ),
                  const SizedBox(width: Gap.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.name ?? 'Unknown Customer',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: Gap.xs),
                        Row(
                          children: [
                            Text(
                              'ID: ${c.customerId ?? "N/A"}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.outline,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (phone != null && phone.isNotEmpty) ...[
                              const SizedBox(width: Gap.sm),
                              Text('•', style: TextStyle(color: scheme.outline)),
                              const SizedBox(width: Gap.sm),
                              Expanded(
                                child: Text(
                                  phone,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: scheme.outline,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (city != null && city.isNotEmpty) ...[
                          const SizedBox(height: Gap.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: scheme.secondaryContainer.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.location_on_outlined, size: 12, color: scheme.onSecondaryContainer),
                                const SizedBox(width: 2),
                                Text(
                                  city,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onSecondaryContainer,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: Gap.sm),
                  Icon(Icons.chevron_right, color: scheme.outline),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
