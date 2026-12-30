import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../core/api_exception.dart';
import '../core/backend_messages.dart';
import '../core/session.dart';
import '../models/sales_order.dart';
import '../models/shipping_method.dart';
import '../services/sales_workflow_service.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/payment_form.dart';

enum _StepStatus { done, current, waiting, upcoming }

class _Step {
  const _Step({
    required this.title,
    required this.hint,
    required this.status,
    this.actionLabel,
    this.onAction,
    this.confirm,
    this.body,
  });
  final String title;
  final String hint;
  final _StepStatus status;
  final String? actionLabel;
  final Future<StepResult> Function()? onAction;

  final String? confirm;

  final Widget? body;
}

class SalesWorkflowScreen extends StatefulWidget {
  const SalesWorkflowScreen({
    super.key,
    required this.docType,
    required this.number,
    required this.customerId,
    this.customerName,
    this.warehouseId,
    this.shippingMethod,
    this.prepaidReceipt,
  });
  final SalesDocType docType;
  final String number;
  final String customerId;
  final String? customerName;
  final String? warehouseId;
  final ShippingMethod? shippingMethod;
  final String? prepaidReceipt;

  @override
  State<SalesWorkflowScreen> createState() => _SalesWorkflowScreenState();
}

class _SalesWorkflowScreenState extends State<SalesWorkflowScreen> {
  late SalesDocType _docType = widget.docType;
  QuoteState? _quote;
  OrderState? _order;
  bool _loading = true;
  bool _busy = false;
  String? _loadError;
  String? _notice;
  HintTone _noticeTone = HintTone.success;
  bool _paid = false;
  bool _payLater = false;

  SalesWorkflowService get _workflow => context.read<Services>().workflow;
  bool get _isQuote => _docType == SalesDocType.quotation;
  String get _symbol => context.read<AppConfig>().currencySymbol;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      if (_isQuote) {
        _quote = await _workflow.quoteState(widget.number);
      } else {
        _order = await _workflow.orderState(widget.number);
      }
    } catch (e) {
      _loadError = e is ApiException ? e.message : e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _isMe(String? employeeId) {
    final me = context.read<Session>().username;
    if (employeeId == null || employeeId.isEmpty || me == null) return false;
    final a = employeeId.toLowerCase(), b = me.toLowerCase();
    return a == b || b.endsWith('_$a');
  }

  Future<void> _run(_Step step) async {
    if (step.confirm != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(step.actionLabel ?? step.title),
          content: Text(step.confirm!),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not yet')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(64, 40)),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(step.actionLabel ?? 'Continue'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final result = await step.onAction!();
      HapticFeedback.mediumImpact();
      if (result.warning != null) {
        _noticeTone = HintTone.warning;
        _notice = '${result.message}, with a warning: ${explainBackendMessage(result.warning!) ?? result.warning}';
      } else {
        _noticeTone = HintTone.success;
        _notice = result.message;
      }
      await _refresh();
    } catch (e) {
      final raw = e is ApiException ? e.message : e.toString();
      _noticeTone = HintTone.error;
      _notice = raw.startsWith('The order is booked') ? raw : (explainBackendMessage(raw) ?? raw);
      await _refresh();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  _StepStatus _status(bool done, bool previousDone) =>
      done ? _StepStatus.done : (previousDone ? _StepStatus.current : _StepStatus.upcoming);

  List<_Step> _quoteSteps(QuoteState q) {
    final approver = q.approvedBy;
    final canApprove = _isMe(approver);
    return [
      const _Step(
        title: 'Quotation saved',
        hint: 'The customer\'s prices are recorded. Nothing has been reserved or charged yet.',
        status: _StepStatus.done,
      ),
      _Step(
        title: 'Book quotation',
        hint: 'Booking locks the quotation and sends it for approval.',
        status: _status(q.booked, true),
        actionLabel: 'Book quotation',
        onAction: () => _workflow.bookQuote(widget.number),
      ),
      _Step(
        title: 'Internal approval',
        hint: canApprove
            ? 'You are the approver on this quotation. Check the prices and discount, then approve. '
                'This is a staff sign-off, not the customer\'s acceptance.'
            : 'Waiting for ${approver ?? 'the approver'} to sign off the prices. This is a staff sign-off, '
                'not the customer\'s acceptance. Ask them to approve it, then tap "Check status".',
        status: q.approved
            ? _StepStatus.done
            : !q.booked
                ? _StepStatus.upcoming
                : (canApprove ? _StepStatus.current : _StepStatus.waiting),
        actionLabel: canApprove ? 'Approve' : 'Check status',
        onAction: canApprove
            ? () => _workflow.approveQuote(widget.number)
            : () async => const StepResult('Status refreshed'),
      ),
      _Step(
        title: 'Convert to order',
        hint: 'Do this once the customer accepts the quotation. It becomes order '
            '${widget.number} (same number) and is booked straight away.',
        status: _status(q.converted, q.approved),
        actionLabel: 'Convert to order',
        confirm: 'Has the customer accepted this quotation? Converting creates and books '
            'order ${widget.number}, reserving stock for it.',
        onAction: () => _workflow.convertQuoteToOrder(widget.number),
      ),
    ];
  }

  List<_Step> _orderSteps(OrderState o) {
    final warehouse = widget.warehouseId == null ? 'the warehouse' : 'warehouse ${widget.warehouseId}';
    final total = o.total == null ? '' : ' for $_symbol${o.total!.toStringAsFixed(2)}';
    final prepaid = widget.prepaidReceipt != null;
    final paidOrSkipped = _paid || _payLater || prepaid;
    return [
      const _Step(
        title: 'Order saved',
        hint: 'The sale is recorded but not yet confirmed.',
        status: _StepStatus.done,
      ),
      o.onHold
          ? _Step(
              title: 'On hold — payment needed',
              hint: "The customer's balance and credit limit don't cover this order, so the ERP put it on hold "
                  'instead of booking it. Once the customer pays (Payment Only, Paystack or a confirmed bank '
                  'transfer), tap Release hold. The order is then booked and invoiced straight away.',
              status: _StepStatus.current,
              actionLabel: 'Release hold',
              confirm: 'Release order ${widget.number}$total? If the payment now covers it, the order is booked '
                  "and invoiced straight away, and the invoice is posted to the customer's account.",
              onAction: () => _workflow.bookThroughInvoice(widget.number, release: true),
            )
          : _Step(
              title: 'Book order',
              hint: "Booking confirms the sale from $warehouse. If the customer's balance and credit limit cover "
                  "it, the order is invoiced straight away. If not, it goes on hold until they pay.",
              status: _status(o.booked, true),
              actionLabel: 'Book order',
              confirm: "Book order ${widget.number}$total? If the customer's balance covers it, the order is "
                  "picked and invoiced straight away and the invoice is posted to their account. If not, it goes "
                  'on hold until they pay.',
              onAction: () => _workflow.bookThroughInvoice(widget.number),
            ),
      _Step(
        title: 'Pick & pack',
        hint: o.backordered
            ? 'This order is on back order — stock is short in $warehouse. You can pick what is '
                'available, but invoicing will be refused until stock arrives.'
            : widget.shippingMethod == ShippingMethod.localPickup
                ? 'Collect the goods from $warehouse, pack them and set them aside for the customer to collect, then confirm here.'
                : 'Collect the goods from $warehouse and pack them for delivery, then confirm here.',
        status: _status(o.picked, o.booked),
        actionLabel: 'Confirm picked & packed',
        onAction: () => _workflow.pickOrder(widget.number),
      ),
      _Step(
        title: 'Invoice',
        hint: 'Creates the customer\'s invoice and posts it to their account, so it shows on '
            'their balance and statement.',
        status: _status(o.invoiced, o.picked),
        actionLabel: 'Create invoice',
        confirm: 'Invoice order ${widget.number}$total? The invoice is posted to the customer\'s '
            'account immediately and can\'t be undone from the app.',
        onAction: () => _workflow.invoiceOrder(widget.number),
      ),
      _Step(
        title: 'Take payment',
        hint: prepaid
            ? 'Already paid by bank transfer${widget.prepaidReceipt!.isEmpty ? '' : ' (receipt ${widget.prepaidReceipt})'}. '
                'Do not take payment again.'
            : _paid
            ? 'Payment recorded.'
            : _payLater
                ? 'Left unpaid — the invoice stays on the customer\'s balance. Use Payment Only '
                    'when they pay.'
                : 'If the customer is paying now, record it against invoice ${o.invoiceNumber ?? ''}. '
                    'Otherwise choose "Customer will pay later".',
        status: _status(paidOrSkipped, o.invoiced),
        body: (o.invoiced && !paidOrSkipped && o.invoiceNumber != null)
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PaymentForm(
                    customerId: widget.customerId,
                    invoiceNumber: o.invoiceNumber!,
                    defaultAmount: o.balanceDue ?? o.total,
                    onPaid: (_) => setState(() {
                      _paid = true;
                      _noticeTone = HintTone.success;
                      _notice = 'Payment recorded against invoice ${o.invoiceNumber}.';
                    }),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _payLater = true),
                    child: const Text('Customer will pay later'),
                  ),
                ],
              )
            : null,
      ),
    ];
  }

  ({String title, String message, HintTone tone}) _summary(List<_Step> steps) {
    final current = steps.where((s) => s.status == _StepStatus.current || s.status == _StepStatus.waiting).firstOrNull;
    if (_isQuote && _quote?.converted == true) {
      return (
        title: 'Quotation accepted',
        message: 'It is now order ${widget.number}. Continue to book, pick, invoice and take payment.',
        tone: HintTone.success,
      );
    }
    if (current == null) {
      return (
        title: 'All done',
        message: _paid || widget.prepaidReceipt != null
            ? 'Order ${widget.number} is invoiced and paid.'
            : 'Order ${widget.number} is invoiced. The balance is on the customer\'s account.',
        tone: HintTone.success,
      );
    }
    return (
      title: current.status == _StepStatus.waiting ? 'Waiting on someone else' : 'Next: ${current.title}',
      message: current.hint,
      tone: current.status == _StepStatus.waiting ? HintTone.warning : HintTone.info,
    );
  }

  void _continueAsOrder() {
    setState(() {
      _docType = SalesDocType.order;
      _notice = null;
    });
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Flexible(child: Text(widget.number, overflow: TextOverflow.ellipsis)),
            const SizedBox(width: Gap.sm),
            DocTypeBadge(isQuote: _isQuote),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Check status',
            icon: const Icon(Icons.refresh),
            onPressed: _loading || _busy ? null : _refresh,
          ),
        ],
      ),
      body: _loading && _quote == null && _order == null
          ? const LoadingView(label: 'Checking document status…')
          : _loadError != null && _quote == null && _order == null
              ? Padding(
                  padding: const EdgeInsets.all(Gap.md),
                  child: HintBanner(
                    tone: HintTone.error,
                    title: 'Couldn\'t load ${widget.number}',
                    message: _loadError!,
                    action: OutlinedButton(onPressed: _refresh, child: const Text('Try again')),
                  ),
                )
              : _buildBody(),
    );
  }

  Widget _buildBody() {
    final steps = _isQuote
        ? (_quote == null ? <_Step>[] : _quoteSteps(_quote!))
        : (_order == null ? <_Step>[] : _orderSteps(_order!));
    final summary = _summary(steps);
    final theme = Theme.of(context);
    final allDone = !steps.any((s) => s.status == _StepStatus.current || s.status == _StepStatus.waiting);

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.all(Gap.md),
        children: [
          _summaryCard(steps, theme),
          const SizedBox(height: Gap.md),
          HintBanner(
            tone: summary.tone,
            title: summary.title,
            message: summary.message,
            action: _isQuote && _quote?.converted == true
                ? FilledButton.icon(
                    icon: const Icon(Icons.arrow_forward),
                    label: Text('Continue with order ${widget.number}'),
                    onPressed: _continueAsOrder,
                  )
                : null,
          ),
          if (_notice != null) ...[
            const SizedBox(height: Gap.sm),
            HintBanner(tone: _noticeTone, message: _notice!),
          ],
          if (_loading) const Padding(padding: EdgeInsets.only(top: Gap.sm), child: LinearProgressIndicator()),
          const SizedBox(height: Gap.md),
          for (var i = 0; i < steps.length; i++) _stepTile(steps[i], i + 1, i == steps.length - 1),
          if (allDone) ...[
            const SizedBox(height: Gap.lg),
            FilledButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Start another sale'),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _summaryCard(List<_Step> steps, ThemeData theme) {
    final scheme = theme.colorScheme;
    final done = steps.where((s) => s.status == _StepStatus.done).length;
    final total = _isQuote ? _quote?.total : _order?.total;
    final label = _isQuote ? 'Quotation' : 'Order';
    Widget fact(IconData icon, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: scheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Flexible(child: Text(text, style: theme.textTheme.bodyMedium, overflow: TextOverflow.ellipsis)),
        ]);
    return ModernCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(widget.customerName ?? widget.customerId,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    overflow: TextOverflow.ellipsis),
              ),
              if (total != null)
                Text('$_symbol${total.toStringAsFixed(2)}',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: scheme.primary)),
            ],
          ),
          const SizedBox(height: Gap.xs),
          Wrap(
            spacing: Gap.md,
            runSpacing: Gap.xs,
            children: [
              fact(Icons.description_outlined, '$label ${widget.number}'),
              if (widget.warehouseId != null) fact(Icons.warehouse_outlined, widget.warehouseId!),
              if (widget.shippingMethod != null) fact(widget.shippingMethod!.icon, widget.shippingMethod!.label),
              if (!_isQuote && _order?.invoiceNumber != null)
                fact(Icons.receipt_outlined, 'Invoice ${_order!.invoiceNumber}'),
            ],
          ),
          if (steps.isNotEmpty) ...[
            const SizedBox(height: Gap.md),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(value: done / steps.length, minHeight: 6),
                  ),
                ),
                const SizedBox(width: Gap.sm),
                Text('$done of ${steps.length}',
                    style: theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _actionButton(_Step step) {
    final waiting = step.status == _StepStatus.waiting;
    final icon = _busy
        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
        : Icon(waiting ? Icons.refresh : Icons.arrow_forward);
    final label = Text(step.actionLabel ?? step.title);
    final onPressed = _busy ? null : () => _run(step);
    return waiting
        ? OutlinedButton.icon(icon: icon, label: label, onPressed: onPressed)
        : FilledButton.icon(icon: icon, label: label, onPressed: onPressed);
  }

  Widget _stepTile(_Step step, int index, bool last) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final (Color dot, Widget glyph) = switch (step.status) {
      _StepStatus.done => (scheme.primary, Icon(Icons.check, size: 16, color: scheme.onPrimary)),
      _StepStatus.current => (scheme.tertiary, Text('$index', style: TextStyle(color: scheme.onTertiary, fontWeight: FontWeight.bold))),
      _StepStatus.waiting => (scheme.secondary, Icon(Icons.hourglass_top, size: 14, color: scheme.onSecondary)),
      _StepStatus.upcoming => (scheme.surfaceContainerHighest, Text('$index', style: TextStyle(color: scheme.outline))),
    };
    final active = step.status == _StepStatus.current || step.status == _StepStatus.waiting;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              CircleAvatar(radius: 14, backgroundColor: dot, child: glyph),
              if (!last) Expanded(child: Container(width: 2, color: scheme.outlineVariant)),
            ],
          ),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: Gap.lg, top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(step.title,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        color: step.status == _StepStatus.upcoming ? scheme.outline : null,
                      )),
                  if (active || step.status == _StepStatus.done) ...[
                    const SizedBox(height: 2),
                    Text(step.hint,
                        style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                  ],
                  if (active && step.body != null) ...[
                    const SizedBox(height: Gap.md),
                    step.body!,
                  ] else if (active && step.onAction != null) ...[
                    const SizedBox(height: Gap.sm),
                    _actionButton(step),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
