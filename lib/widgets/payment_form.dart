import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../core/api_exception.dart';
import '../core/backend_messages.dart';
import '../models/field_tracking.dart';
import '../services/lookup_service.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import 'common.dart';

class PaymentForm extends StatefulWidget {
  const PaymentForm({
    super.key,
    required this.customerId,
    required this.invoiceNumber,
    this.defaultAmount,
    required this.onPaid,
  });
  final String customerId;
  final String invoiceNumber;
  final double? defaultAmount;
  final ValueChanged<String?> onPaid;

  @override
  State<PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends State<PaymentForm> {
  late final TextEditingController _amountCtrl;
  final _referenceCtrl = TextEditingController();
  List<LookupOption> _types = [], _banks = [], _branches = [];
  String? _type, _bank, _branch;
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final amount = widget.defaultAmount;
    _amountCtrl = TextEditingController(
        text: amount == null || amount <= 0 ? '' : amount.toStringAsFixed(2));
    _load();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _referenceCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final lookups = context.read<Services>().lookups;
    Future<List<LookupOption>> safe(Future<List<LookupOption>> f) => f.catchError((_) => <LookupOption>[]);
    final results = await Future.wait([
      safe(lookups.receiptTypes()),
      safe(lookups.banks()),
      safe(lookups.branches()),
    ]);
    if (!mounted) return;
    setState(() {
      _types = results[0];
      _banks = results[1];
      _branches = results[2];
      _type = _types.where((t) => t.id.toLowerCase() == 'cash').firstOrNull?.id;
      if (_banks.length == 1) _bank = _banks.first.id;
      if (_branches.length == 1) _branch = _branches.first.id;
      _loading = false;
    });
  }

  String? get _nextStep {
    final amount = double.tryParse(_amountCtrl.text);
    if (_type == null) return 'Choose how the customer paid.';
    if (amount == null || amount <= 0) return 'Enter the amount received.';
    if (_bank == null) return 'Choose the bank account the money goes into.';
    if (_branch == null) return 'Choose the branch receiving the payment.';
    if (_type!.toLowerCase() != 'cash' && _referenceCtrl.text.trim().isEmpty) {
      return 'Enter the cheque / transfer reference so finance can match it.';
    }
    return null;
  }

  Future<void> _submit() async {
    final next = _nextStep;
    if (next != null) {
      setState(() => _error = next);
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final reference = _referenceCtrl.text.trim();
      final services = context.read<Services>();
      final receiptId = await services.receipts.applyPayment(
            customerId: widget.customerId,
            invoiceNumber: widget.invoiceNumber,
            receiptTypeId: _type!,
            bankId: _bank!,
            branchCode: _branch!,
            reference: reference.isEmpty ? 'INV ${widget.invoiceNumber}' : reference,
            amount: double.parse(_amountCtrl.text),
          );
      services.tracking.recordVisitInBackground(
        type: FieldVisitType.payment,
        customerId: widget.customerId,
        documentNumber: receiptId ?? widget.invoiceNumber,
      );
      HapticFeedback.mediumImpact();
      widget.onPaid(receiptId);
    } catch (e) {
      final raw = e is ApiException ? e.message : e.toString();
      if (mounted) setState(() => _error = explainBackendMessage(raw) ?? raw);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  DropdownButtonFormField<String> _picker(String label, List<LookupOption> options, String? value,
      ValueChanged<String?> onChanged,
      {String? emptyHint}) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        helperText: options.isEmpty ? (emptyHint ?? 'No options returned by the server') : null,
      ),
      items: options
          .map((o) => DropdownMenuItem(value: o.id, child: Text(o.display, overflow: TextOverflow.ellipsis)))
          .toList(),
      onChanged: options.isEmpty ? null : onChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Padding(padding: EdgeInsets.all(Gap.lg), child: LinearProgressIndicator());
    final next = _nextStep;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _picker('How did the customer pay?', _types, _type, (v) => setState(() => _type = v)),
        const SizedBox(height: Gap.md),
        TextField(
          controller: _amountCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Amount received',
            prefixText: context.watch<AppConfig>().currencySymbol,
            helperText: widget.defaultAmount == null
                ? null
                : 'Invoice balance: ${widget.defaultAmount!.toStringAsFixed(2)} — enter less for a part payment',
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: Gap.md),
        _picker('Deposit bank account', _banks, _bank, (v) => setState(() => _bank = v),
            emptyHint: 'The server returned no bank accounts — see BACKEND_GAPS.md'),
        const SizedBox(height: Gap.md),
        _picker('Receiving branch', _branches, _branch, (v) => setState(() => _branch = v)),
        const SizedBox(height: Gap.md),
        TextField(
          controller: _referenceCtrl,
          decoration: const InputDecoration(
            labelText: 'Cheque / transfer reference',
            helperText: 'Optional for cash',
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: Gap.md),
        if (_error != null) ...[
          HintBanner(tone: HintTone.error, title: 'Payment not recorded', message: _error!),
          const SizedBox(height: Gap.md),
        ] else if (next != null) ...[
          HintBanner(message: next),
          const SizedBox(height: Gap.md),
        ],
        FilledButton.icon(
          icon: _submitting
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.payments_outlined),
          label: const Text('Record payment'),
          onPressed: _submitting ? null : _submit,
        ),
      ],
    );
  }
}
