import 'dart:io';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../core/money.dart';
import '../models/bank_transfer.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class PaymentConfirmationsScreen extends StatefulWidget {
  const PaymentConfirmationsScreen({super.key});

  @override
  State<PaymentConfirmationsScreen> createState() => _PaymentConfirmationsScreenState();
}

class _PaymentConfirmationsScreenState extends State<PaymentConfirmationsScreen> {
  bool _loading = true;
  Object? _error;
  List<BankTransfer> _transfers = const [];
  String? _busyId;
  BankTransferStatus _filter = BankTransferStatus.pending;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final filter = _filter;
      final transfers = await context.read<Services>().bankTransfers.byStatus(filter);
      if (mounted && filter == _filter) setState(() => _transfers = transfers);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _viewProof(BankTransfer t) async {
    setState(() => _busyId = t.transferId);
    try {
      final proof = await context.read<Services>().bankTransfers.proof(t);
      final dir = await getTemporaryDirectory();
      final name = (t.proofFileName ?? 'proof').replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final file = File('${dir.path}/transfer_${t.transferId}_$name');
      await file.writeAsBytes(proof.bytes);
      await OpenFilex.open(file.path, type: proof.contentType);
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _confirm(BankTransfer t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm this payment?'),
        content: Text(
          'Only confirm once ${naira(t.amount)}${t.reference == null ? '' : ' with reference ${t.reference}'} shows on the '
          '${t.bankName ?? 'bank'} statement. A receipt will be created on ${t.customerName ?? t.customerId}\'s account. '
          'Then book order ${t.orderNumber} from Orders on the dashboard.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Confirm payment')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _run(t, () async {
      final message = await context.read<Services>().bankTransfers.confirm(t);
      if (mounted) showApiSuccess(context, message ?? 'Payment confirmed');
    });
  }

  Future<void> _reject(BankTransfer t) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => _RejectDialog(transfer: t),
    );
    if (reason == null || !mounted) return;
    await _run(t, () async {
      await context.read<Services>().bankTransfers.reject(t, reason);
      if (mounted) showApiSuccess(context, 'Transfer rejected. The customer will see your reason.');
    });
  }

  Future<void> _run(BankTransfer t, Future<void> Function() action) async {
    setState(() => _busyId = t.transferId);
    try {
      await action();
      await _load();
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bank transfers'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.sm),
            child: SegmentedButton<BankTransferStatus>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: BankTransferStatus.pending, label: Text('To confirm')),
                ButtonSegment(value: BankTransferStatus.confirmed, label: Text('Confirmed')),
                ButtonSegment(value: BankTransferStatus.rejected, label: Text('Rejected')),
              ],
              selected: {_filter},
              onSelectionChanged: (s) {
                setState(() {
                  _filter = s.first;
                  _transfers = const [];
                });
                _load();
              },
            ),
          ),
        ),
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
                  message: 'Could not load payments',
                  subtitle: _error.toString(),
                ),
              )
            : _transfers.isEmpty
            ? SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: EmptyState(
                  icon: Icons.task_alt_outlined,
                  message: switch (_filter) {
                    BankTransferStatus.pending => 'Nothing to confirm',
                    BankTransferStatus.confirmed => 'No confirmed transfers yet',
                    BankTransferStatus.rejected => 'No rejected transfers',
                  },
                  subtitle: _filter == BankTransferStatus.pending
                      ? 'Bank transfers customers send in will appear here.'
                      : null,
                ),
              )
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(Gap.md),
                children: [
                  if (_filter == BankTransferStatus.pending) ...[
                    const HintBanner(
                      message:
                          'Open the proof, find the transfer on the bank statement, then confirm or reject. '
                          'Confirming creates the receipt; then book the order from Orders on the dashboard.',
                    ),
                    const SizedBox(height: Gap.md),
                  ],
                  ..._transfers.map(_card),
                ],
              ),
      ),
    );
  }

  Widget _card(BankTransfer t) {
    final textTheme = Theme.of(context).textTheme;
    final busy = _busyId == t.transferId;
    final submitted = t.submittedDate?.toLocal().toString().split('.').first;
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.sm),
      child: ModernCard(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(t.customerName ?? t.customerId, style: textTheme.titleMedium)),
                Text(naira(t.amount), style: textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: Gap.xs),
            Text('Order ${t.orderNumber}${t.orderTotal == null ? '' : ' · total ${naira(t.orderTotal)}'}'),
            Text('${t.bankName ?? 'Bank'} ${t.accountNumber ?? ''}${t.reference == null ? '' : ' · ref ${t.reference}'}'),
            if (submitted != null) Text('Sent $submitted', style: textTheme.bodySmall),
            if (t.status == BankTransferStatus.confirmed) ...[
              const SizedBox(height: Gap.sm),
              HintBanner(
                dense: true,
                tone: HintTone.success,
                message: 'Confirmed${t.reviewedBy == null ? '' : ' by ${t.reviewedBy}'}'
                    '${t.receiptId == null ? '' : ' · receipt ${t.receiptId}'}',
              ),
            ],
            if (t.status == BankTransferStatus.rejected) ...[
              const SizedBox(height: Gap.sm),
              HintBanner(
                dense: true,
                tone: HintTone.warning,
                message: 'Rejected${t.reviewedBy == null ? '' : ' by ${t.reviewedBy}'}'
                    '${t.rejectionReason == null ? '' : ': ${t.rejectionReason}'}',
              ),
            ],
            if (t.status == BankTransferStatus.pending && !t.amountMatchesOrder) ...[
              const SizedBox(height: Gap.sm),
              const HintBanner(
                dense: true,
                tone: HintTone.warning,
                message: 'Amount no longer matches the order total. Check the order before confirming.',
              ),
            ],
            const SizedBox(height: Gap.sm),
            Wrap(
              spacing: Gap.sm,
              runSpacing: Gap.xs,
              children: [
                OutlinedButton.icon(
                  icon: Icon(t.proofIsPdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined),
                  label: const Text('View proof'),
                  onPressed: busy ? null : () => _viewProof(t),
                ),
                if (t.status == BankTransferStatus.pending) ...[
                  OutlinedButton(onPressed: busy ? null : () => _reject(t), child: const Text('Reject')),
                  FilledButton(
                    onPressed: busy ? null : () => _confirm(t),
                    child: busy
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Confirm'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RejectDialog extends StatefulWidget {
  const _RejectDialog({required this.transfer});
  final BankTransfer transfer;

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  final _reason = TextEditingController();

  static const _suggestions = [
    'Payment not found on our statement',
    'Amount does not match the order total',
    'Proof is unclear or incomplete',
  ];

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reject this transfer?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.transfer.customerName ?? widget.transfer.customerId} will see this reason and can send new proof.',
            ),
            const SizedBox(height: Gap.sm),
            Wrap(
              spacing: Gap.xs,
              runSpacing: Gap.xs,
              children: _suggestions
                  .map((s) => ActionChip(label: Text(s), onPressed: () => setState(() => _reason.text = s)))
                  .toList(),
            ),
            const SizedBox(height: Gap.sm),
            TextField(
              controller: _reason,
              maxLength: 250,
              maxLines: 3,
              minLines: 1,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Reason'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(
          onPressed: _reason.text.trim().isEmpty ? null : () => Navigator.of(context).pop(_reason.text.trim()),
          child: const Text('Reject'),
        ),
      ],
    );
  }
}
