import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../core/json_keys.dart';
import '../core/session.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'customer_entry_screen.dart';
import 'new_sales_screen.dart';
import 'orders_screen.dart';
import 'payment_confirmations_screen.dart';
import 'payment_only_screen.dart';

class InvoiceListScreen extends StatefulWidget {
  const InvoiceListScreen({super.key});

  @override
  State<InvoiceListScreen> createState() => _InvoiceListScreenState();
}

class _InvoiceListScreenState extends State<InvoiceListScreen> {
  List<dynamic> _invoices = [];
  bool _loading = true;
  Object? _error;
  int _pendingTransfers = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    _loadPendingTransfers();
    try {
      final invoices = await context.read<Services>().invoices.getAll();
      if (mounted) setState(() => _invoices = invoices);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadPendingTransfers() async {
    try {
      final pending = await context.read<Services>().bankTransfers.pending();
      if (mounted) setState(() => _pendingTransfers = pending.length);
    } catch (_) {
      if (mounted) setState(() => _pendingTransfers = 0);
    }
  }

  Future<void> _openConfirmations() async {
    HapticFeedback.lightImpact();
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PaymentConfirmationsScreen()));
    if (mounted) _loadPendingTransfers();
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  double _calculateTotalSales() {
    double total = 0.0;
    for (var inv in _invoices) {
      if (inv is Map<String, dynamic>) {
        final val = jsonValue(inv, 'Total');
        if (val is num) {
          total += val.toDouble();
        } else if (val is String) {
          total += double.tryParse(val) ?? 0.0;
        }
      }
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final currencySymbol = context.watch<AppConfig>().currencySymbol;
    final theme = Theme.of(context);
    final totalSales = _calculateTotalSales();

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Dashboard',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: Badge(
              isLabelVisible: _pendingTransfers > 0,
              label: Text('$_pendingTransfers'),
              child: const Icon(Icons.account_balance_outlined, color: Colors.white),
            ),
            tooltip: 'Bank transfers',
            onPressed: _openConfirmations,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_outlined, color: Colors.white),
            tooltip: 'Refresh data',
            onPressed: _load,
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppTheme.primaryGradient,
        ),
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: _load,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: Gap.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_getGreeting()},',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          session.username ?? 'Sales Representative',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: Gap.xs),
                        Text(
                          'Here is your sales performance overview.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (_pendingTransfers > 0)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, 0),
                      child: HintBanner(
                        dense: true,
                        tone: HintTone.warning,
                        title: _pendingTransfers == 1
                            ? '1 bank transfer to confirm'
                            : '$_pendingTransfers bank transfers to confirm',
                        message: 'Check the proof against the bank statement',
                        onTap: _openConfirmations,
                      ),
                    ),

                  const SizedBox(height: Gap.md),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Gap.md),
                    child: ModernCard(
                      isGlass: true,
                      padding: const EdgeInsets.all(Gap.md),
                      onTap: () {
                        HapticFeedback.lightImpact();
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OrdersScreen()));
                      },
                      child: Row(
                        children: [
                          const Icon(Icons.local_shipping_outlined, color: Colors.lightGreenAccent, size: 28),
                          const SizedBox(width: Gap.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Orders',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Book, pick and invoice orders',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: Colors.white),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: Gap.md),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Gap.md),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 11,
                          child: Column(
                            children: [
                              SizedBox(
                                height: 160,
                                child: ModernCard(
                                  isGlass: true,
                                  padding: const EdgeInsets.all(Gap.md),
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    _load();
                                  },
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Total Sales',
                                            style: theme.textTheme.labelLarge?.copyWith(
                                              color: Colors.white.withValues(alpha: 0.7),
                                            ),
                                          ),
                                          const Icon(
                                            Icons.monetization_on_outlined,
                                            color: Colors.greenAccent,
                                            size: 20,
                                          ),
                                        ],
                                      ),
                                      const Spacer(),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          _loading ? '...' : '$currencySymbol${totalSales.toStringAsFixed(0)}',
                                          style: theme.textTheme.displayMedium?.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      const MiniSparkline(),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: Gap.md),
                              SizedBox(
                                height: 95,
                                child: ModernCard(
                                  isGlass: true,
                                  padding: const EdgeInsets.all(Gap.md),
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    Navigator.of(context).push(
                                      MaterialPageRoute(builder: (_) => const NewSalesScreen()),
                                    );
                                  },
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.add_shopping_cart_outlined,
                                        color: Colors.cyanAccent,
                                        size: 28,
                                      ),
                                      const SizedBox(height: Gap.xs),
                                      Text(
                                        'New Order',
                                        style: theme.textTheme.labelLarge?.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: Gap.md),
                        Expanded(
                          flex: 9,
                          child: Column(
                            children: [
                              SizedBox(
                                height: 100,
                                child: StatCard(
                                  label: 'Invoices',
                                  value: _loading ? '...' : _invoices.length.toString(),
                                  icon: Icons.receipt_outlined,
                                  color: Colors.blueAccent,
                                  isGlass: true,
                                ),
                              ),
                              const SizedBox(height: Gap.md),
                              SizedBox(
                                height: 155,
                                child: ModernCard(
                                  isGlass: true,
                                  padding: const EdgeInsets.all(Gap.md),
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    Navigator.of(context).push(
                                      MaterialPageRoute(builder: (_) => const CustomerEntryScreen()),
                                    );
                                  },
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Icon(
                                        Icons.people_alt_outlined,
                                        color: Colors.orangeAccent,
                                        size: 28,
                                      ),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Customers',
                                            style: theme.textTheme.titleMedium?.copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'View & Manage',
                                            style: theme.textTheme.labelSmall?.copyWith(
                                              color: Colors.white.withValues(alpha: 0.6),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: Gap.lg),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Gap.md),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Recent Invoices',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        if (!_loading && _invoices.isNotEmpty)
                          Text(
                            'Showing ${_invoices.length}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.6),
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: Gap.sm),

                  _buildInvoiceList(theme, currencySymbol),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInvoiceList(ThemeData theme, String currencySymbol) {
    if (_loading) {
      return ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 3,
        itemBuilder: (_, _) => const SkeletonListTile(),
      );
    }

    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(Gap.lg),
        child: ModernCard(
          isGlass: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 40, color: Colors.redAccent),
              const SizedBox(height: Gap.sm),
              const Text(
                'Could not load invoices',
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: Gap.sm),
              OutlinedButton(
                onPressed: _load,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_invoices.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Gap.xl),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.description_outlined, size: 48, color: Colors.white.withValues(alpha: 0.55)),
              const SizedBox(height: Gap.md),
              const Text(
                'No invoices yet',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16),
              ),
              const SizedBox(height: Gap.xs),
              Text(
                'Create a new order to generate invoices.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 14),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _invoices.length,
      padding: const EdgeInsets.symmetric(horizontal: Gap.md),
      itemBuilder: (context, index) {
        final inv = _invoices[index] as Map<String, dynamic>;
        final number = (jsonValue(inv, 'InvoiceNumber') ?? jsonValue(inv, 'OrderNumber'))?.toString();
        final customerId = jsonValue(inv, 'CustomerId')?.toString() ?? '';
        final totalVal = jsonValue(inv, 'Total');
        final double totalNum = totalVal is num
            ? totalVal.toDouble()
            : (totalVal is String ? (double.tryParse(totalVal) ?? 0.0) : 0.0);
        final total = totalNum.toStringAsFixed(2);

        return Padding(
          padding: const EdgeInsets.only(bottom: Gap.sm),
          child: ModernCard(
            isGlass: true,
            padding: const EdgeInsets.all(Gap.md),
            onTap: number == null
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => PaymentOnlyScreen(
                        invoiceNumber: number,
                        customerId: customerId,
                      ),
                    ));
                  },
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.1),
                      width: 1,
                    ),
                  ),
                  child: const Icon(Icons.receipt_long, color: Colors.white),
                ),
                const SizedBox(width: Gap.md),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        number ?? 'Unknown Invoice',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Cust: $customerId',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$currencySymbol$total',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: Colors.greenAccent,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF3F8CFF), Color(0xFF005BEA)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF005BEA).withValues(alpha: 0.3),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        'PAY NOW',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class MiniSparkline extends StatelessWidget {
  const MiniSparkline({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(double.infinity, 32),
      painter: _SparklinePainter(),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.greenAccent.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.greenAccent.withValues(alpha: 0.25),
          Colors.greenAccent.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, size.height * 0.7);
    path.cubicTo(
      size.width * 0.25, size.height * 0.8,
      size.width * 0.4, size.height * 0.2,
      size.width * 0.55, size.height * 0.4,
    );
    path.cubicTo(
      size.width * 0.7, size.height * 0.6,
      size.width * 0.85, size.height * 0.1,
      size.width, size.height * 0.3,
    );

    final fillPath = Path.from(path);
    fillPath.lineTo(size.width, size.height);
    fillPath.lineTo(0, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
