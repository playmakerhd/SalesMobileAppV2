import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/money.dart';
import '../../models/bank_transfer.dart';
import '../../models/sales_order.dart';
import '../../services/services.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

const _maxProofBytes = 5 * 1024 * 1024;

class BankTransferScreen extends StatefulWidget {
  const BankTransferScreen({super.key, required this.order, this.previous});
  final SalesOrder order;
  final BankTransfer? previous;

  @override
  State<BankTransferScreen> createState() => _BankTransferScreenState();
}

class _BankTransferScreenState extends State<BankTransferScreen> {
  bool _loading = true;
  Object? _error;
  List<CustomerPaymentAccount> _accounts = const [];
  String? _bankId;
  String? _fileName;
  Uint8List? _bytes;
  bool _submitting = false;

  double get _amount => widget.order.total ?? 0;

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
      final accounts = await context.read<Services>().bankTransfers.accounts();
      if (!mounted) return;
      setState(() {
        _accounts = accounts;
        _bankId = accounts.length == 1 ? accounts.first.bankId : _bankId;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _copy(String label, String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) showApiSuccess(context, '$label copied');
  }

  Future<void> _pickProof() async {
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: 'Choose proof of payment',
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
        compressionQuality: 80,
      );
      if (file == null) return;
      final size = await file.length();
      if (size > _maxProofBytes) {
        if (mounted) showApiError(context, 'That file is larger than 5 MB. Choose a smaller photo or PDF.');
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _fileName = file.name;
        _bytes = bytes;
      });
    } catch (e) {
      if (mounted) showApiError(context, e);
    }
  }

  String? get _missing {
    if (_bankId == null) return 'Choose the account you paid into.';
    if (_bytes == null) return 'Attach proof of payment.';
    return null;
  }

  Future<void> _submit() async {
    final missing = _missing;
    if (missing != null) {
      showApiError(context, missing);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send for confirmation?'),
        content: Text(
          'You are confirming that you transferred exactly ${naira(_amount)} for order ${widget.order.orderNumber}. '
          'We will check it against our bank statement before your order is processed.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Send')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _submitting = true);
    try {
      await context.read<Services>().bankTransfers.submit(
            customerId: widget.order.customerId ?? '',
            orderNumber: widget.order.orderNumber ?? '',
            bankId: _bankId!,
            amount: _amount,
            fileName: _fileName!,
            bytes: _bytes!,
          );
      if (!mounted) return;
      showApiSuccess(context, 'Sent. We will let you know once your payment is confirmed.');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text('Pay ${widget.order.orderNumber ?? ''} by transfer')),
      body: _loading
          ? const LoadingView()
          : _error != null
              ? EmptyState(icon: Icons.error_outline, message: 'Could not load bank details', subtitle: _error.toString())
              : _accounts.isEmpty
                  ? const EmptyState(
                      icon: Icons.account_balance_outlined,
                      message: 'Bank transfer is not available yet',
                      subtitle: 'No account has been set up for customer payments. Pay with Paystack, or contact us.',
                    )
                  : ListView(
                      padding: const EdgeInsets.all(Gap.md),
                      children: [
                        if (widget.previous?.status == BankTransferStatus.rejected) ...[
                          HintBanner(
                            tone: HintTone.error,
                            title: 'Your last transfer was not accepted',
                            message: widget.previous!.rejectionReason ?? 'Please check the details and send new proof.',
                          ),
                          const SizedBox(height: Gap.md),
                        ],
                        ModernCard(
                          padding: const EdgeInsets.all(Gap.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Amount to transfer', style: textTheme.labelLarge),
                              const SizedBox(height: Gap.xs),
                              Row(
                                children: [
                                  Expanded(child: Text(naira(_amount), style: textTheme.headlineSmall)),
                                  IconButton(
                                    tooltip: 'Copy amount',
                                    icon: const Icon(Icons.copy_outlined),
                                    onPressed: () => _copy('Amount', _amount.toStringAsFixed(2)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: Gap.sm),
                        HintBanner(
                          tone: HintTone.warning,
                          title: 'Transfer exactly ${naira(_amount)}',
                          message: 'The amount must match your order total to the kobo. '
                              'Transfers for more or less cannot be confirmed, and your order will not be processed.',
                        ),
                        const SizedBox(height: Gap.lg),
                        Text('1. Pay into this account', style: textTheme.titleMedium),
                        const SizedBox(height: Gap.sm),
                        ..._accounts.map(_accountCard),
                        const SizedBox(height: Gap.lg),
                        Text('2. Upload proof of payment', style: textTheme.titleMedium),
                        const SizedBox(height: Gap.sm),
                        OutlinedButton.icon(
                          icon: Icon(_bytes == null ? Icons.upload_file_outlined : Icons.check_circle_outline),
                          label: Text(_fileName ?? 'Attach proof of payment'),
                          onPressed: _submitting ? null : _pickProof,
                        ),
                        const SizedBox(height: Gap.xs),
                        Text('A screenshot or PDF of your bank receipt. JPG, PNG or PDF, up to 5 MB.',
                            style: textTheme.bodySmall),
                        const SizedBox(height: Gap.lg),
                        FilledButton(
                          onPressed: _submitting ? null : _submit,
                          child: _submitting
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Text('Send for confirmation'),
                        ),
                        const SizedBox(height: Gap.sm),
                        const HintBanner(
                          message: 'Your order is processed once we confirm the money has arrived. '
                              'If something does not match, we will tell you why and you can send new proof.',
                        ),
                      ],
                    ),
    );
  }

  Widget _accountCard(CustomerPaymentAccount account) {
    final selected = _bankId == account.bankId;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.sm),
      child: ModernCard(
        padding: const EdgeInsets.all(Gap.md),
        onTap: () => setState(() => _bankId = account.bankId),
        child: Row(
          children: [
            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? scheme.primary : scheme.onSurfaceVariant),
            const SizedBox(width: Gap.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(account.bankName, style: Theme.of(context).textTheme.titleMedium),
                  Text(account.accountNumber, style: Theme.of(context).textTheme.titleLarge),
                  if (account.accountName != null) Text(account.accountName!),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Copy account number',
              icon: const Icon(Icons.copy_outlined),
              onPressed: () => _copy('Account number', account.accountNumber),
            ),
          ],
        ),
      ),
    );
  }
}
