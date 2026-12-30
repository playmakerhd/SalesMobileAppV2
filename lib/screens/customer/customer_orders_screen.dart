import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/customer_guidance.dart';
import '../../core/money.dart';
import '../../state/customer_refresh.dart';
import '../../core/session.dart';
import '../../models/bank_transfer.dart';
import '../../models/sales_order.dart';
import '../../services/services.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'customer_order_detail_screen.dart';
import 'customer_place_order_screen.dart';

class CustomerOrdersScreen extends StatefulWidget {
  const CustomerOrdersScreen({super.key});

  @override
  State<CustomerOrdersScreen> createState() => _CustomerOrdersScreenState();
}

class _CustomerOrdersScreenState extends State<CustomerOrdersScreen> {
  bool _loading = true;
  List<SalesOrder> _orders = const [];
  Map<String, BankTransfer> _payments = const {};
  Object? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    CustomerRefresh.instance.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    CustomerRefresh.instance.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) _load();
  }

  Future<void> _load() async {
    final customerId = context.read<Session>().customerId;
    if (customerId == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final services = context.read<Services>();
      final paymentsFuture =
          services.bankTransfers.latestByOrder(customerId).catchError((_) => <String, BankTransfer>{});
      final orders = await services.orders.byCustomerId(customerId);
      orders.sort((a, b) => (b.orderDate ?? DateTime(0)).compareTo(a.orderDate ?? DateTime(0)));
      final payments = await paymentsFuture;
      if (mounted) {
        setState(() {
          _orders = orders;
          _payments = payments;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _placeOrder() async {
    final placed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const CustomerPlaceOrderScreen()),
    );
    if (placed == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _placeOrder,
        icon: const Icon(Icons.add),
        label: const Text('New Order'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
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
                : _orders.isEmpty
                    ? const SingleChildScrollView(
                        physics: AlwaysScrollableScrollPhysics(),
                        child: EmptyState(
                          icon: Icons.receipt_long_outlined,
                          message: 'No orders yet',
                          subtitle: 'Tap "New Order" to browse the catalogue and place one',
                        ),
                      )
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 80),
                        itemCount: _orders.length + 1,
                        itemBuilder: (context, i) {
                          if (i == 0) {
                            return const Padding(
                              padding: EdgeInsets.only(bottom: Gap.md),
                              child: HintBanner(
                                dense: true,
                                message: 'Tap an order to follow its progress. Pull down to refresh.',
                              ),
                            );
                          }
                          final index = i - 1;
                          final order = _orders[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: Gap.sm),
                            child: ModernCard(
                              padding: const EdgeInsets.all(Gap.md),
                              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => CustomerOrderDetailScreen(order: order, payment: _payments[order.orderNumber]),
                              )),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(order.orderNumber ?? '-',
                                            style: Theme.of(context).textTheme.titleMedium),
                                        Text(CustomerGuidance.statusLine(order, _payments[order.orderNumber])),
                                        if (order.invoiceNumber case final invoice? when invoice.trim().isNotEmpty)
                                          Text('Invoice $invoice',
                                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                    color: Theme.of(context).colorScheme.primary,
                                                    fontWeight: FontWeight.w600,
                                                  )),
                                      ],
                                    ),
                                  ),
                                  Text(naira(order.total ?? 0)),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
