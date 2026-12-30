import 'dart:io';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../models/customer.dart';
import '../services/report_service.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'customer_entry_screen.dart';

class _ReportDef {
  const _ReportDef(this.kind, this.title, this.description, this.icon, {this.dated = false, this.perCustomer = false});
  final ReportKind kind;
  final String title;
  final String description;
  final IconData icon;
  final bool dated;
  final bool perCustomer;
}

const _sections = <(String, List<_ReportDef>)>[
  (
    'Sales',
    [
      _ReportDef(ReportKind.orders, 'Orders', 'Every sales order placed in the period', Icons.receipt_long_outlined,
          dated: true),
      _ReportDef(ReportKind.closedOrders, 'Closed orders', 'Orders completed in the period', Icons.task_alt_outlined,
          dated: true),
      _ReportDef(ReportKind.invoices, 'Invoices', 'Invoices with subtotal, tax and total', Icons.description_outlined,
          dated: true),
      _ReportDef(ReportKind.receipts, 'Payments received', 'Posted customer receipts in the period',
          Icons.payments_outlined,
          dated: true),
    ],
  ),
  (
    'Customers',
    [
      _ReportDef(ReportKind.customerBalances, 'Customer balances', 'What each customer owes, by customer type',
          Icons.account_balance_wallet_outlined,
          dated: true),
      _ReportDef(ReportKind.customerStatement, 'Customer statement', 'Account activity for one customer',
          Icons.person_search_outlined,
          dated: true, perCustomer: true),
      _ReportDef(ReportKind.customerListing, 'Customer list', 'All customers with contact details',
          Icons.people_alt_outlined),
    ],
  ),
  (
    'Inventory',
    [
      _ReportDef(ReportKind.inventoryListing, 'Item list', 'Items with prices and costs', Icons.inventory_2_outlined),
    ],
  ),
];

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: ListView(
        padding: const EdgeInsets.all(Gap.md),
        children: [
          const HintBanner(message: 'Choose a report, set the dates or customer if asked, and it opens as a PDF.'),
          for (final (title, reports) in _sections) ...[
            const SizedBox(height: Gap.lg),
            Text(title, style: textTheme.titleMedium),
            const SizedBox(height: Gap.sm),
            for (final report in reports)
              Padding(
                padding: const EdgeInsets.only(bottom: Gap.sm),
                child: ModernCard(
                  padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: Gap.sm),
                  onTap: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    builder: (_) => _ReportSheet(report: report),
                  ),
                  child: Row(
                    children: [
                      Icon(report.icon, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: Gap.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(report.title, style: textTheme.titleMedium),
                            Text(report.description, style: textTheme.bodySmall),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _ReportSheet extends StatefulWidget {
  const _ReportSheet({required this.report});
  final _ReportDef report;

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  late DateTimeRange _range;
  Customer? _customer;
  bool _generating = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _range = DateTimeRange(start: DateTime(now.year, now.month - 2, 1), end: DateTime(now.year, now.month, now.day));
  }

  static String _format(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      initialDateRange: _range,
    );
    if (picked != null) setState(() => _range = picked);
  }

  void _pickCustomer() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => CustomerEntryScreen(onSelect: (c) => setState(() => _customer = c)),
    ));
  }

  Future<void> _generate() async {
    if (widget.report.perCustomer && _customer?.customerId == null) {
      showApiError(context, 'Choose a customer first.');
      return;
    }
    setState(() => _generating = true);
    try {
      final doc = await context.read<Services>().reports.generate(
            widget.report.kind,
            from: widget.report.dated ? _range.start : null,
            to: widget.report.dated ? _range.end : null,
            customerId: _customer?.customerId,
          );
      final dir = await getTemporaryDirectory();
      final ext = doc.mimeType.contains('pdf') ? 'pdf' : 'bin';
      final file = File('${dir.path}/${widget.report.kind.name}_${DateTime.now().millisecondsSinceEpoch}.$ext');
      await file.writeAsBytes(doc.bytes);
      if (!mounted) return;
      Navigator.of(context).pop();
      await OpenFilex.open(file.path, type: doc.mimeType);
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.md + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(report.title, style: Theme.of(context).textTheme.titleLarge),
            Text(report.description),
            const SizedBox(height: Gap.md),
            if (report.perCustomer)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline),
                title: Text(_customer?.customerName ?? _customer?.customerId ?? 'Choose customer'),
                subtitle: _customer == null ? null : Text(_customer!.customerId ?? ''),
                trailing: const Icon(Icons.chevron_right),
                onTap: _generating ? null : _pickCustomer,
              ),
            if (report.dated)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.date_range_outlined),
                title: Text('${_format(_range.start)} to ${_format(_range.end)}'),
                subtitle: const Text('Tap to change the dates'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _generating ? null : _pickRange,
              ),
            const SizedBox(height: Gap.md),
            FilledButton.icon(
              icon: _generating
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.picture_as_pdf_outlined),
              label: Text(_generating ? 'Generating…' : 'Generate PDF'),
              onPressed: _generating ? null : _generate,
            ),
            if (_generating) ...[
              const SizedBox(height: Gap.sm),
              Text('Large reports can take up to a minute.', style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}
