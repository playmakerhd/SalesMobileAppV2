import 'package:flutter/material.dart';
import '../../core/json_keys.dart';
import '../../core/money.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

String? documentDate(Map<String, dynamic> m, String key) {
  final raw = jsonValue(m, key)?.toString();
  if (raw == null || raw.isEmpty) return null;
  final parsed = DateTime.tryParse(raw);
  if (parsed == null || parsed.year <= 1900) return null;
  return parsed.toString().split(' ').first;
}

double documentAmount(Map<String, dynamic> m, String key) {
  final v = jsonValue(m, key);
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? 0;
  return 0;
}

String? _text(Map<String, dynamic> m, String key) {
  final v = jsonValue(m, key)?.toString();
  return (v == null || v.isEmpty) ? null : v;
}

List<Map<String, dynamic>> _lines(Map<String, dynamic> m, String key) {
  final v = jsonValue(m, key);
  if (v is! List) return const [];
  return v.whereType<Map<String, dynamic>>().toList();
}

class CustomerInvoiceDetailScreen extends StatelessWidget {
  const CustomerInvoiceDetailScreen({super.key, required this.invoice});
  final Map<String, dynamic> invoice;

  @override
  Widget build(BuildContext context) {
    final number = _text(invoice, 'InvoiceNumber') ?? 'Invoice';
    final balance = documentAmount(invoice, 'BalanceDue');
    final lines = _lines(invoice, 'Details');
    return Scaffold(
      appBar: AppBar(title: Text('Invoice $number')),
      body: ListView(
        padding: const EdgeInsets.all(Gap.md),
        children: [
          _DocumentHeader(
            number: number,
            status: _text(invoice, 'Status'),
            facts: [
              if (documentDate(invoice, 'InvoiceDate') case final d?) 'Invoiced $d',
              if (documentDate(invoice, 'InvoiceDueDate') case final d?) 'Due $d',
              if (_text(invoice, 'OrderNumber') case final o?) 'Order $o',
            ],
          ),
          const SizedBox(height: Gap.md),
          if (balance > 0)
            HintBanner(
              tone: HintTone.warning,
              title: '${naira(balance)} still to pay',
              message: 'A payment held on your account is not counted here until it is matched to this invoice.',
            )
          else
            const HintBanner(
              tone: HintTone.success,
              title: 'Paid in full',
              message: 'Nothing is owed on this invoice.',
            ),
          const SizedBox(height: Gap.lg),
          Text('Items', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Gap.sm),
          if (lines.isEmpty)
            const EmptyState(icon: Icons.inventory_2_outlined, message: 'No line items')
          else
            ...lines.map((line) => _LineCard(
                  title: _text(line, 'Description') ?? _text(line, 'ItemId') ?? 'Item',
                  subtitle:
                      'Qty ${documentAmount(line, 'OrderQty').toStringAsFixed(0)} × ${naira(documentAmount(line, 'ItemUnitPrice'))}',
                  amount: documentAmount(line, 'Total'),
                )),
          const SizedBox(height: Gap.lg),
          Text('Summary', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Gap.sm),
          TotalsRow('Sub Total', naira(documentAmount(invoice, 'Subtotal'))),
          TotalsRow('Tax', naira(documentAmount(invoice, 'TaxAmount'))),
          const Divider(),
          TotalsRow('Total', naira(documentAmount(invoice, 'Total')), emphasize: true),
          TotalsRow('Paid', naira(documentAmount(invoice, 'AmountPaid'))),
          TotalsRow('Balance due', naira(balance), emphasize: true),
        ],
      ),
    );
  }
}

class CustomerReceiptDetailScreen extends StatelessWidget {
  const CustomerReceiptDetailScreen({super.key, required this.receipt});
  final Map<String, dynamic> receipt;

  @override
  Widget build(BuildContext context) {
    final number = _text(receipt, 'ReceiptId') ?? 'Payment';
    final unapplied = documentAmount(receipt, 'UnAppliedAmount');
    final lines = _lines(receipt, 'ReceiptsDetails')
        .where((l) => _text(l, 'DocumentNumber') != null && documentAmount(l, 'AppliedAmount') != 0)
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text('Payment $number')),
      body: ListView(
        padding: const EdgeInsets.all(Gap.md),
        children: [
          _DocumentHeader(
            number: number,
            status: _text(receipt, 'Status'),
            facts: [
              if (documentDate(receipt, 'TransactionDate') case final d?) 'Paid $d',
              if (_text(receipt, 'ReceiptTypeId') case final t?) 'Method $t',
              if (_text(receipt, 'CheckNumber') case final r?) 'Reference $r',
            ],
          ),
          if (_text(receipt, 'Notes') case final notes?) ...[
            const SizedBox(height: Gap.md),
            HintBanner(tone: HintTone.info, title: 'Note', message: notes),
          ],
          const SizedBox(height: Gap.lg),
          Text('Applied to', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Gap.sm),
          if (lines.isEmpty)
            const EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              message: 'Held on your account',
              subtitle: 'This payment has not been matched to a specific invoice yet.',
            )
          else
            ...lines.map((line) => _LineCard(
                  title: 'Invoice ${_text(line, 'DocumentNumber')}',
                  subtitle: documentDate(line, 'DocumentDate'),
                  amount: documentAmount(line, 'AppliedAmount'),
                )),
          const SizedBox(height: Gap.lg),
          Text('Summary', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Gap.sm),
          TotalsRow('Amount', naira(documentAmount(receipt, 'Amount')), emphasize: true),
          if (unapplied > 0) TotalsRow('Not yet applied', naira(unapplied)),
        ],
      ),
    );
  }
}

class _DocumentHeader extends StatelessWidget {
  const _DocumentHeader({required this.number, required this.status, required this.facts});
  final String number;
  final String? status;
  final List<String> facts;

  @override
  Widget build(BuildContext context) {
    return ModernCard(
      padding: const EdgeInsets.all(Gap.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: Text(number, style: Theme.of(context).textTheme.titleLarge)),
              if (status != null) Chip(label: Text(status!)),
            ],
          ),
          for (final fact in facts) ...[
            const SizedBox(height: Gap.xs),
            Text(fact),
          ],
        ],
      ),
    );
  }
}

class _LineCard extends StatelessWidget {
  const _LineCard({required this.title, required this.subtitle, required this.amount});
  final String title;
  final String? subtitle;
  final double amount;

  @override
  Widget build(BuildContext context) {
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
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  if (subtitle != null) Text(subtitle!),
                ],
              ),
            ),
            Text(naira(amount)),
          ],
        ),
      ),
    );
  }
}
