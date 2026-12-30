import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/money.dart';
import '../../core/customer_guidance.dart';
import '../../core/order_status.dart';
import '../../state/customer_refresh.dart';
import '../../core/session.dart';
import '../../models/bank_transfer.dart';
import '../../models/customer.dart';
import '../../models/sales_order.dart';
import '../../services/services.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'customer_order_detail_screen.dart';
import 'customer_place_order_screen.dart';

class CustomerDashboardScreen extends StatefulWidget {
  const CustomerDashboardScreen({super.key});

  @override
  State<CustomerDashboardScreen> createState() => _CustomerDashboardScreenState();
}

class _CustomerDashboardScreenState extends State<CustomerDashboardScreen> {
  bool _loading = true;
  Customer? _customer;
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
      final results = await Future.wait([
        services.customers.getById(customerId),
        services.orders.byCustomerId(customerId),
      ]);
      final payments = await paymentsFuture;
      if (!mounted) return;
      setState(() {
        _customer = results[0] as Customer?;
        _orders = results[1] as List<SalesOrder>;
        _payments = payments;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final openOrders = _orders.where((o) => o.isOpenForCustomer).length;

    return Scaffold(
      appBar: AppBar(title: Text('Hi, ${session.customerName ?? "Customer"}')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const LoadingView()
            : _error != null
                ? SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: EmptyState(
                      icon: Icons.error_outline,
                      message: 'Could not load your account',
                      subtitle: _error.toString(),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(Gap.md),
                    children: [
                      Builder(builder: (context) {
                        final g = CustomerGuidance.dashboard(_orders, payments: _payments);
                        return HintBanner(
                          tone: g.tone,
                          title: g.title,
                          message: g.message,
                          action: _orders.isEmpty
                              ? FilledButton.icon(
                                  style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                                  icon: const Icon(Icons.add_shopping_cart),
                                  label: const Text('Place an order'),
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => const CustomerPlaceOrderScreen()),
                                  ),
                                )
                              : null,
                        );
                      }),
                      const SizedBox(height: Gap.md),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: Gap.md,
                        crossAxisSpacing: Gap.md,
                        childAspectRatio: 1.4,
                        children: [
                          StatCard(
                            label: 'Account Balance',
                            value: naira(_customer?.accountBalance ?? 0),
                            icon: Icons.account_balance_wallet_outlined,
                          ),
                          StatCard(
                            label: 'Credit Limit',
                            value: naira(_customer?.creditLimit ?? 0),
                            icon: Icons.credit_score_outlined,
                          ),
                          StatCard(
                            label: 'In Progress',
                            value: '$openOrders',
                            icon: Icons.pending_actions_outlined,
                          ),
                          StatCard(
                            label: 'All Orders',
                            value: '${_orders.length}',
                            icon: Icons.receipt_long_outlined,
                          ),
                        ],
                      ),
                      const SizedBox(height: Gap.lg),
                      Text('Recent Orders', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: Gap.sm),
                      if (_orders.isEmpty)
                        const EmptyState(
                          icon: Icons.receipt_long_outlined,
                          message: 'No orders yet',
                        )
                      else
                        ..._orders.take(5).map((o) => Padding(
                              padding: const EdgeInsets.only(bottom: Gap.sm),
                              child: ModernCard(
                                padding: const EdgeInsets.all(Gap.md),
                                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                                  builder: (_) => CustomerOrderDetailScreen(order: o, payment: _payments[o.orderNumber]),
                                )),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(o.orderNumber ?? '-',
                                              style: Theme.of(context).textTheme.titleMedium),
                                          Text(CustomerGuidance.statusLine(o, _payments[o.orderNumber])),
                                        ],
                                      ),
                                    ),
                                    Text(naira(o.total ?? 0)),
                                  ],
                                ),
                              ),
                            )),
                    ],
                  ),
      ),
    );
  }
}
