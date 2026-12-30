import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../core/debouncer.dart';
import '../models/item.dart';
import '../models/order_detail.dart';
import '../services/services.dart';
import '../state/order_draft.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/items_total.dart';
import 'misc_charges_screen.dart';

class ItemsEntryScreen extends StatefulWidget {
  const ItemsEntryScreen({super.key});

  @override
  State<ItemsEntryScreen> createState() => _ItemsEntryScreenState();
}

enum _SortBy { name, id }
enum _ItemMode { all, stock, service }

class _ItemsEntryScreenState extends State<ItemsEntryScreen> {
  final _searchCtrl = TextEditingController();
  final _debouncer = Debouncer();
  List<InventoryItem> _items = [];
  bool _loading = false;
  Object? _error;
  _SortBy _sortBy = _SortBy.name;
  _ItemMode _mode = _ItemMode.all;
  final Map<String, InventoryItem> _selectedItems = {};
  bool _showSelectedPanel = false;
  String? _activeMiscItemId;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _debouncer.dispose();
    super.dispose();
  }

  Future<void> _search(String term) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final services = context.read<Services>();
      final modeParam = switch (_mode) {
        _ItemMode.all => null,
        _ItemMode.stock => 'Stock',
        _ItemMode.service => 'Service',
      };
      var results = term.trim().isEmpty
          ? await services.items.listAll(mode: modeParam)
          : await services.items.searchByName(term);
      if (term.trim().isNotEmpty && modeParam != null) {
        results = results
            .where((i) => (i.itemTypeId ?? '').toLowerCase() == modeParam.toLowerCase())
            .toList();
      }
      results.sort((a, b) => _sortBy == _SortBy.name
          ? (a.description ?? '').compareTo(b.description ?? '')
          : a.itemId.compareTo(b.itemId));
      if (!mounted) return;
      final onDraft = _draftItemIds(context.read<OrderDraft>());
      setState(() {
        _items = results;
        for (final item in results) {
          if (onDraft.contains(item.itemId)) _selectedItems.putIfAbsent(item.itemId, () => item);
        }
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Set<String> _draftItemIds(OrderDraft draft) =>
      draft.order.details.map((d) => d.itemId).whereType<String>().toSet();

  void _removeItem(InventoryItem item) {
    HapticFeedback.lightImpact();
    final draft = context.read<OrderDraft>();
    draft.removeLastLineOf(item.itemId);
    if (draft.lineCountFor(item.itemId) == 0) {
      setState(() {
        _selectedItems.remove(item.itemId);
        if (_activeMiscItemId == item.itemId) _activeMiscItemId = null;
      });
    }
    showApiSuccess(context, 'One line of ${item.description ?? item.itemId} removed');
  }

  void _addItem(InventoryItem item) {
    HapticFeedback.lightImpact();
    final draft = context.read<OrderDraft>();
    draft.addLine(OrderDetailLine(
      itemId: item.itemId,
      description: item.description,
      itemUnitPrice: item.unitPrice,
      orderQty: 1,
    ));
    setState(() {
      _selectedItems[item.itemId] = item;
      _activeMiscItemId = item.itemId;
    });
    final count = draft.lineCountFor(item.itemId);
    final name = item.description ?? item.itemId;
    showApiSuccess(context, count == 1 ? '$name added to order' : '$name added again ($count lines)');
  }

  void _openMiscCharges({InventoryItem? forItem}) {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<OrderDraft>(),
        child: MiscChargesScreen(contextItem: forItem),
      ),
    ));
  }

  void _continue() {
    HapticFeedback.lightImpact();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final draft = context.watch<OrderDraft>();
    final lineCount = draft.order.details.length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Items Entry'),
        actions: [
          IconButton(
            icon: Icon(_showSelectedPanel ? Icons.visibility : Icons.visibility_outlined),
            tooltip: 'Show selected items',
            onPressed: _selectedItems.isEmpty
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    setState(() => _showSelectedPanel = !_showSelectedPanel);
                  },
          ),
          IconButton(
            icon: const Icon(Icons.receipt_long_outlined),
            tooltip: 'Misc. Charge',
            onPressed: () => _openMiscCharges(forItem: _selectedItems[_activeMiscItemId]),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(Gap.md),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => _debouncer.run(() => _search(v)),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search Item No or Item Description',
                    ),
                  ),
                ),
                const SizedBox(width: Gap.sm),
                PopupMenuButton<_SortBy>(
                  icon: const Icon(Icons.sort),
                  tooltip: 'Sort by',
                  onSelected: (v) {
                    setState(() => _sortBy = v);
                    _search(_searchCtrl.text);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: _SortBy.name, child: Text('Sort by name')),
                    PopupMenuItem(value: _SortBy.id, child: Text('Sort by item no.')),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.md),
            child: SegmentedButton<_ItemMode>(
              segments: const [
                ButtonSegment(value: _ItemMode.all, label: Text('All')),
                ButtonSegment(value: _ItemMode.stock, label: Text('Stock')),
                ButtonSegment(value: _ItemMode.service, label: Text('Service')),
              ],
              selected: {_mode},
              onSelectionChanged: (v) {
                setState(() => _mode = v.first);
                _search(_searchCtrl.text);
              },
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            child: (_showSelectedPanel && _selectedItems.isNotEmpty)
                ? _buildSelectedPanel()
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: Gap.sm),
          Expanded(child: _buildList()),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Gap.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (lineCount > 0) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: Gap.sm),
                  child: Text(
                    'Tap an item again to add another line of it, or tap − to remove its latest line.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ),
                ItemsTotal(draft: draft),
                const SizedBox(height: Gap.xs),
              ],
              FilledButton(
                onPressed: lineCount == 0 ? null : _continue,
                child: Text(switch (lineCount) {
                  0 => 'Continue',
                  1 => 'Continue (1 line)',
                  _ => 'Continue ($lineCount lines)',
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedPanel() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.sm),
      child: Container(
        padding: const EdgeInsets.all(Gap.sm),
        decoration: BoxDecoration(
          color: scheme.primaryContainer.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Selected — tap to set which item Misc. Charge applies to',
              style: theme.textTheme.labelMedium?.copyWith(color: scheme.outline),
            ),
            const SizedBox(height: Gap.xs),
            Wrap(
              spacing: Gap.xs,
              runSpacing: Gap.xs,
              children: _selectedItems.values.map((item) {
                final isActive = item.itemId == _activeMiscItemId;
                return ChoiceChip(
                  label: Text(item.description ?? item.itemId),
                  selected: isActive,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() => _activeMiscItemId = item.itemId);
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList() {
    if (_loading && _items.isEmpty) {
      return ListView.builder(itemCount: 6, itemBuilder: (_, _) => const SkeletonListTile());
    }
    if (_error != null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.error_outline, size: 48, color: Theme.of(context).colorScheme.error),
          const SizedBox(height: Gap.sm),
          const Text('Could not load items', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: Gap.sm),
          OutlinedButton(onPressed: () => _search(_searchCtrl.text), child: const Text('Retry')),
        ]),
      );
    }
    if (_items.isEmpty) {
      return const EmptyState(icon: Icons.inventory_2_outlined, message: 'No items found');
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final draft = context.watch<OrderDraft>();

    return RefreshIndicator(
      onRefresh: () => _search(_searchCtrl.text),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _items.length,
        padding: const EdgeInsets.symmetric(horizontal: Gap.md),
        itemBuilder: (context, index) {
          final item = _items[index];
          final price = item.unitPrice != null ? item.unitPrice!.toStringAsFixed(2) : '0.00';
          final lineCount = draft.lineCountFor(item.itemId);
          final selected = lineCount > 0;
          final isService = (item.itemTypeId ?? '').toLowerCase() == 'service';
          final isInactive = item.isActive == false;
          final description = item.description;
          final subtitleParts = <String>[
            if (item.itemCategoryId != null) item.itemCategoryId!,
            if (item.itemUom != null) item.itemUom!,
          ];
          const animDuration = Duration(milliseconds: 180);
          const animCurve = Curves.easeOutCubic;

          return Padding(
            padding: const EdgeInsets.only(bottom: Gap.sm),
            child: AnimatedContainer(
              duration: animDuration,
              curve: animCurve,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected ? scheme.primary : Colors.transparent,
                  width: 2,
                ),
              ),
              child: AnimatedOpacity(
                duration: animDuration,
                opacity: isInactive ? 0.5 : 1,
                child: ModernCard(
                  padding: const EdgeInsets.all(Gap.md),
                  onTap: isInactive ? null : () => _addItem(item),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: animDuration,
                        curve: animCurve,
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: selected
                              ? scheme.primary.withValues(alpha: 0.15)
                              : scheme.secondaryContainer.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: AnimatedSwitcher(
                          duration: animDuration,
                          child: Icon(
                            selected
                                ? Icons.check
                                : (isService ? Icons.design_services_outlined : Icons.inventory_2_outlined),
                            key: ValueKey(selected),
                            color: selected ? scheme.primary : scheme.secondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: Gap.md),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ID: ${item.itemId}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.outline,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    description ?? 'No description',
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      fontStyle: description == null ? FontStyle.italic : null,
                                      color: description == null ? scheme.outline : null,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (isInactive) ...[
                                  const SizedBox(width: Gap.xs),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: scheme.errorContainer,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'Inactive',
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: scheme.onErrorContainer,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (subtitleParts.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                subtitleParts.join(' · '),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.outline,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: Gap.sm),

                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${context.watch<AppConfig>().currencySymbol}$price',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: scheme.primary,
                            ),
                          ),
                          const SizedBox(height: Gap.xs),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (selected) ...[
                                IconButton(
                                  key: ValueKey('remove-${item.itemId}'),
                                  tooltip: 'Remove latest line',
                                  constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                                  padding: EdgeInsets.zero,
                                  icon: Icon(Icons.remove_circle_outline, color: scheme.error, size: 24),
                                  onPressed: () => _removeItem(item),
                                ),
                                Text(
                                  lineCount == 1 ? '1 line' : '$lineCount lines',
                                  style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(width: Gap.sm),
                              ],
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: scheme.primaryContainer,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.add, color: scheme.onPrimaryContainer, size: 16),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
