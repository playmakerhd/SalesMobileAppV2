import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/money.dart';
import '../core/order_status.dart';
import '../models/bank_transfer.dart';
import '../models/customer.dart';
import '../models/sales_order.dart';
import '../models/shipping_method.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'sales_workflow_screen.dart';

enum _OrderFilter { toBook, toPick, toInvoice, all }

extension on _OrderFilter {
  String get label => switch (this) {
        _OrderFilter.toBook => 'To book',
        _OrderFilter.toPick => 'To pick',
        _OrderFilter.toInvoice => 'To invoice',
        _OrderFilter.all => 'All',
      };

  bool matches(SalesOrder o) => switch (this) {
        _OrderFilter.toBook => o.posted != true,
        _OrderFilter.toPick => o.posted == true && o.picked != true && o.invoiced != true,
        _OrderFilter.toInvoice => o.picked == true && o.invoiced != true,
        _OrderFilter.all => true,
      };
}

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final _search = TextEditingController();
  bool _loading = true;
  Object? _error;
  List<SalesOrder> _orders = const [];
  Map<String, String> _names = const {};
  Map<String, BankTransfer> _transfers = const {};
  _OrderFilter _filter = _OrderFilter.toBook;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final services = context.read<Services>();
      final namesFuture = services.customers.search('').catchError((_) => <Customer>[]);
      final transfersFuture = Future.wait([
        services.bankTransfers.byStatus(BankTransferStatus.pending),
        services.bankTransfers.byStatus(BankTransferStatus.confirmed),
      ]).catchError((_) => <List<BankTransfer>>[]);
      final orders = await services.orders.list();
      final customers = await namesFuture;
      final transferLists = await transfersFuture;
      final transfers = <String, BankTransfer>{};
      for (final t in transferLists.expand((l) => l)) {
        transfers.putIfAbsent(t.orderNumber, () => t);
      }
      if (!mounted) return;
      setState(() {
        _orders = orders;
        _names = {
          for (final c in customers)
            if (c.customerId != null && c.customerName != null) c.customerId!: c.customerName!,
        };
        _transfers = transfers;
        if (_filter == _OrderFilter.toBook && !orders.any(_OrderFilter.toBook.matches)) {
          _filter = _OrderFilter.all;
        }
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<SalesOrder> get _visible {
    final term = _search.text.trim().toLowerCase();
    return _orders.where((o) {
      if (!_filter.matches(o)) return false;
      if (term.isEmpty) return true;
      final name = _names[o.customerId] ?? '';
      return (o.orderNumber ?? '').toLowerCase().contains(term) ||
          (o.customerId ?? '').toLowerCase().contains(term) ||
          name.toLowerCase().contains(term);
    }).toList();
  }

  static String _stage(SalesOrder o) {
    if (o.invoiced == true) return 'Invoiced';
    if (o.picked == true) return 'Packed';
    if (o.posted == true) return o.backordered == true ? 'Booked · back order' : 'Booked';
    if (o.onHold) return 'On hold · awaiting payment';
    return 'Not booked';
  }

  Future<void> _open(SalesOrder o) async {
    final transfer = _transfers[o.orderNumber];
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SalesWorkflowScreen(
        docType: SalesDocType.order,
        number: o.orderNumber ?? '',
        customerId: o.customerId ?? '',
        customerName: _names[o.customerId],
        warehouseId: o.warehouseId,
        shippingMethod: ShippingMethod.fromId(o.shipMethodId),
        prepaidReceipt: transfer?.status == BankTransferStatus.confirmed ? (transfer!.receiptId ?? '') : null,
      ),
    ));
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading && _orders.isEmpty
            ? const LoadingView()
            : _error != null
                ? SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: EmptyState(
                      icon: Icons.error_outline,
                      message: 'Could not load orders',
                      subtitle: _error.toString(),
                    ),
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(Gap.md),
                    children: [
                      TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: 'Search order number or customer',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _search.text.isEmpty
                              ? null
                              : IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () => setState(_search.clear),
                                ),
                        ),
                      ),
                      const SizedBox(height: Gap.sm),
                      Wrap(
                        spacing: Gap.xs,
                        runSpacing: Gap.xs,
                        children: [
                          for (final f in _OrderFilter.values)
                            ChoiceChip(
                              label: Text('${f.label} (${_orders.where(f.matches).length})'),
                              selected: _filter == f,
                              onSelected: (_) => setState(() => _filter = f),
                            ),
                        ],
                      ),
                      const SizedBox(height: Gap.md),
                      if (visible.isEmpty)
                        EmptyState(
                          icon: Icons.receipt_long_outlined,
                          message: _orders.isEmpty ? 'No orders yet' : 'No orders here',
                          subtitle: _orders.isEmpty ? null : 'Try another filter or search.',
                        )
                      else
                        ...visible.map(_card),
                    ],
                  ),
      ),
    );
  }

  Widget _card(SalesOrder o) {
    final textTheme = Theme.of(context).textTheme;
    final transfer = _transfers[o.orderNumber];
    final date = o.orderDate?.toLocal().toString().split(' ').first;
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.sm),
      child: ModernCard(
        padding: const EdgeInsets.all(Gap.md),
        onTap: () => _open(o),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(o.orderNumber ?? '-', style: textTheme.titleMedium),
                  Text(_names[o.customerId] ?? o.customerId ?? ''),
                  Text(
                    [_stage(o), ?date].join(' · '),
                    style: textTheme.bodySmall,
                  ),
                  if (transfer != null) ...[
                    const SizedBox(height: Gap.xs),
                    Text(
                      transfer.status == BankTransferStatus.confirmed
                          ? 'Paid by bank transfer${transfer.receiptId == null ? '' : ' · ${transfer.receiptId}'}'
                          : 'Bank transfer waiting for confirmation',
                      style: textTheme.bodySmall?.copyWith(
                        color: transfer.status == BankTransferStatus.confirmed
                            ? Colors.green.shade700
                            : Theme.of(context).colorScheme.tertiary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(naira(o.total ?? 0), style: textTheme.titleSmall),
                const Icon(Icons.chevron_right),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
