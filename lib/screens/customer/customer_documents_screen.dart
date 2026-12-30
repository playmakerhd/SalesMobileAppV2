import 'dart:io';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../../core/money.dart';
import '../../state/customer_refresh.dart';
import '../../core/session.dart';
import '../../services/services.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'customer_document_detail_screen.dart';

dynamic _field(Map<String, dynamic> m, List<String> keys) {
  for (final k in keys) {
    if (m.containsKey(k) && m[k] != null) return m[k];
  }
  return null;
}

class CustomerDocumentsScreen extends StatefulWidget {
  const CustomerDocumentsScreen({super.key});

  @override
  State<CustomerDocumentsScreen> createState() => _CustomerDocumentsScreenState();
}

class _CustomerDocumentsScreenState extends State<CustomerDocumentsScreen> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Documents'),
          bottom: const TabBar(tabs: [
            Tab(text: 'Invoices'),
            Tab(text: 'Payments'),
            Tab(text: 'Statement'),
          ]),
        ),
        body: const TabBarView(children: [
          _DocumentListTab(kind: _DocKind.invoice),
          _DocumentListTab(kind: _DocKind.receipt),
          _StatementTab(),
        ]),
      ),
    );
  }
}

enum _DocKind { invoice, receipt }

class _DocumentListTab extends StatefulWidget {
  const _DocumentListTab({required this.kind});
  final _DocKind kind;

  @override
  State<_DocumentListTab> createState() => _DocumentListTabState();
}

class _DocumentListTabState extends State<_DocumentListTab> {
  bool _loading = true;
  List<dynamic> _items = const [];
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
      final items = widget.kind == _DocKind.invoice
          ? await services.invoices.postedByCustomerId(customerId)
          : await services.receipts.postedByCustomerId(customerId);
      if (mounted) setState(() => _items = items);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingView();
    if (_error != null) {
      return RefreshIndicator(
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: EmptyState(
            icon: Icons.error_outline,
            message: widget.kind == _DocKind.invoice ? 'Could not load invoices' : 'Could not load payments',
            subtitle: _error.toString(),
          ),
        ),
      );
    }
    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: EmptyState(
            icon: widget.kind == _DocKind.invoice ? Icons.receipt_outlined : Icons.payments_outlined,
            message: widget.kind == _DocKind.invoice ? 'No invoices yet' : 'No payments yet',
            subtitle: widget.kind == _DocKind.invoice
                ? 'Invoices appear here once an order has been confirmed and invoiced.'
                : 'Payments you make appear here with their receipt numbers.',
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(Gap.md),
        itemCount: _items.length,
        itemBuilder: (context, index) {
          final raw = _items[index];
          final m = raw is Map<String, dynamic> ? raw : <String, dynamic>{};
          final isInvoice = widget.kind == _DocKind.invoice;
          final number = isInvoice
              ? _field(m, const ['InvoiceNumber', 'invoiceNumber'])
              : _field(m, const ['ReceiptId', 'ReceiptNumber', 'receiptId']);
          final date = documentDate(m, isInvoice ? 'InvoiceDate' : 'TransactionDate');
          final amount = documentAmount(m, isInvoice ? 'Total' : 'Amount');
          return Padding(
            padding: const EdgeInsets.only(bottom: Gap.sm),
            child: ModernCard(
              padding: const EdgeInsets.all(Gap.md),
              onTap: m.isEmpty
                  ? null
                  : () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => isInvoice
                            ? CustomerInvoiceDetailScreen(invoice: m)
                            : CustomerReceiptDetailScreen(receipt: m),
                      )),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${number ?? '-'}', style: Theme.of(context).textTheme.titleMedium),
                        if (date != null) Text(date),
                      ],
                    ),
                  ),
                  Text(naira(amount)),
                  const SizedBox(width: Gap.xs),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StatementTab extends StatefulWidget {
  const _StatementTab();

  @override
  State<_StatementTab> createState() => _StatementTabState();
}

class _StatementTabState extends State<_StatementTab> {
  DateTime _from = DateTime.now().subtract(const Duration(days: 30));
  DateTime _to = DateTime.now();
  bool _generating = false;

  Future<void> _pickDate({required bool isFrom}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? _from : _to,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => isFrom ? _from = picked : _to = picked);
    }
  }

  Future<void> _generate() async {
    final customerId = context.read<Session>().customerId;
    if (customerId == null) return;
    setState(() => _generating = true);
    try {
      final report = await context.read<Services>().statements.getCustomerStatement(
            customerId: customerId,
            periodFrom: _from,
            periodTo: _to,
          );
      final dir = await getTemporaryDirectory();
      final ext = report.mimeType.contains('pdf') ? 'pdf' : (report.mimeType.contains('excel') ? 'xls' : 'csv');
      final file = File('${dir.path}/statement_${DateTime.now().millisecondsSinceEpoch}.$ext');
      await file.writeAsBytes(report.bytes);
      if (!mounted) return;
      await OpenFilex.open(file.path);
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  static String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(Gap.lg),
      children: [
        Text('Account Statement', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: Gap.sm),
        const HintBanner(
          message: 'Tap From and To to choose a date range, then generate a PDF of your account activity.',
        ),
        const SizedBox(height: Gap.lg),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('From'),
          trailing: Text(_formatDate(_from)),
          leading: const Icon(Icons.event_outlined),
          onTap: () => _pickDate(isFrom: true),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('To'),
          trailing: Text(_formatDate(_to)),
          leading: const Icon(Icons.event_outlined),
          onTap: () => _pickDate(isFrom: false),
        ),
        const SizedBox(height: Gap.lg),
        FilledButton.icon(
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: _generating ? const Text('Generating…') : const Text('Generate Statement'),
          onPressed: _generating ? null : _generate,
        ),
      ],
    );
  }
}
