import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/json_keys.dart';
import '../../core/money.dart';
import '../../core/order_status.dart';
import '../../state/customer_refresh.dart';
import '../../core/session.dart';
import '../../models/bank_transfer.dart';
import '../../models/sales_order.dart';
import '../../services/services.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'bank_transfer_screen.dart';
import 'payment_checkout_screen.dart';

class CustomerPaymentsScreen extends StatefulWidget {
  const CustomerPaymentsScreen({super.key});

  @override
  State<CustomerPaymentsScreen> createState() => _CustomerPaymentsScreenState();
}

class _CustomerPaymentsScreenState extends State<CustomerPaymentsScreen> {
  bool _loading = true;
  List<SalesOrder> _orders = const [];
  Map<String, BankTransfer> _transfers = const {};
  Map<String, double> _invoiceBalances = const {};
  double? _accountBalance;
  Object? _error;
  String? _payingOrderNumber;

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
      final transfersFuture = services.bankTransfers
          .latestByOrder(customerId)
          .catchError((_) => <String, BankTransfer>{});
      final invoicesFuture = services.invoices.postedByCustomerId(customerId).catchError((_) => <dynamic>[]);
      final customerFuture = services.customers.getById(customerId).catchError((_) => null);
      final orders = await services.orders.byCustomerId(customerId);
      orders.sort((a, b) => (b.orderDate ?? DateTime(0)).compareTo(a.orderDate ?? DateTime(0)));
      final latest = await transfersFuture;
      final invoices = await invoicesFuture;
      final customer = await customerFuture;
      final balances = <String, double>{};
      for (final row in invoices.whereType<Map<String, dynamic>>()) {
        final orderNumber = jsonValue(row, 'OrderNumber')?.toString();
        final due = (jsonValue(row, 'BalanceDue') as num?)?.toDouble();
        if (orderNumber != null && due != null) balances[orderNumber] = (balances[orderNumber] ?? 0) + due;
      }
      if (mounted) {
        setState(() {
          _orders = orders;
          _transfers = latest;
          _invoiceBalances = balances;
          _accountBalance = customer?.accountBalance;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _choosePayment(SalesOrder order) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.sm),
              child: Text(
                'Pay ${naira(order.total ?? 0)} for ${order.orderNumber ?? 'this order'}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.credit_card_outlined),
              title: const Text('Paystack'),
              subtitle: const Text('Card, USSD or bank transfer through Paystack. Confirmed instantly.'),
              onTap: () => Navigator.of(context).pop('paystack'),
            ),
            ListTile(
              leading: const Icon(Icons.account_balance_outlined),
              title: const Text('Bank transfer'),
              subtitle: const Text('Transfer to our account and upload proof. Confirmed by our team.'),
              onTap: () => Navigator.of(context).pop('transfer'),
            ),
            const SizedBox(height: Gap.sm),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'paystack') {
      await _pay(order);
      return;
    }
    final sent = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BankTransferScreen(order: order, previous: _transfers[order.orderNumber]),
      ),
    );
    if (sent == true && mounted) CustomerRefresh.instance.changed();
  }

  Future<void> _pay(SalesOrder order) async {
    setState(() => _payingOrderNumber = order.orderNumber);
    try {
      final start = await context.read<Services>().paymentGateway.initializeForOrder(order);
      if (!mounted) return;
      if (start.coveredByCredit) {
        showApiSuccess(context, 'Nothing to pay — your account credit covers this order.');
        return;
      }
      final checkout = start.checkout;
      if (checkout == null) {
        showApiError(context, 'Payment couldn\'t be started. Please try again, or contact us if it keeps happening.');
        return;
      }
      await Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => PaymentCheckoutScreen(url: checkout.authorizationUrl)));
      if (mounted) CustomerRefresh.instance.changed();
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _payingOrderNumber = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Payments')),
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
                  icon: Icons.payments_outlined,
                  message: 'Nothing to pay yet',
                  subtitle: 'Orders you place will appear here so you can pay for them.',
                ),
              )
            : ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(Gap.md),
                itemCount: _orders.length + 1,
                itemBuilder: (context, i) {
                  if (i == 0) {
                    return const Padding(
                      padding: EdgeInsets.only(bottom: Gap.md),
                      child: HintBanner(
                        title: 'How paying works',
                        message:
                            'Tap Pay, then choose Paystack to pay instantly, or Bank transfer to pay into our account '
                            'and upload proof. Bank transfers must be for the exact order total and are confirmed by our team '
                            'before your order is processed.',
                      ),
                    );
                  }
                  final order = _orders[i - 1];
                  final paying = _payingOrderNumber == order.orderNumber;
                  final transfer = _transfers[order.orderNumber];
                  final need = paymentNeedFor(
                    order,
                    transferOpen: transfer != null && transfer.status != BankTransferStatus.rejected,
                    invoiceBalanceDue: _invoiceBalances[order.orderNumber],
                    accountBalance: _accountBalance,
                  );
                  final blocked = need != PaymentNeed.pay;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: Gap.sm),
                    child: ModernCard(
                      padding: const EdgeInsets.all(Gap.md),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(order.orderNumber ?? '-', style: Theme.of(context).textTheme.titleMedium),
                                Text('${order.customerStatus} · ${naira(order.total ?? 0)}'),
                                if (transfer != null) ...[
                                  const SizedBox(height: Gap.xs),
                                  _TransferStatus(transfer: transfer),
                                ],
                              ],
                            ),
                          ),
                          if (need == PaymentNeed.paid || need == PaymentNeed.coveredByBalance)
                            Chip(
                              avatar: const Icon(Icons.check_circle_outline, size: 18),
                              label: Text(need == PaymentNeed.paid ? 'Paid' : 'Covered by balance'),
                            )
                          else
                            FilledButton(
                              style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
                              onPressed: paying || blocked ? null : () => _choosePayment(order),
                              child: paying
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : Text(transfer?.status == BankTransferStatus.rejected ? 'Pay again' : 'Pay'),
                            ),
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

class _TransferStatus extends StatelessWidget {
  const _TransferStatus({required this.transfer});
  final BankTransfer transfer;

  @override
  Widget build(BuildContext context) {
    final (tone, title, message) = switch (transfer.status) {
      BankTransferStatus.pending => (
        HintTone.info,
        'Transfer awaiting confirmation',
        'We are checking ${naira(transfer.amount)}${transfer.reference == null ? '' : ' (ref ${transfer.reference})'} against our bank statement.',
      ),
      BankTransferStatus.confirmed => (
        HintTone.success,
        'Payment confirmed',
        transfer.receiptId == null
            ? 'Thank you. Your order will now be processed.'
            : 'Receipt ${transfer.receiptId}. Your order will now be processed.',
      ),
      BankTransferStatus.rejected => (
        HintTone.error,
        'Transfer not accepted',
        '${transfer.rejectionReason ?? 'Please check the details.'} Tap Pay again to send new proof.',
      ),
    };
    return HintBanner(dense: true, tone: tone, title: title, message: message);
  }
}
