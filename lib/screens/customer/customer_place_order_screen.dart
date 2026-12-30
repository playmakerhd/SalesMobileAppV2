import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../config/app_config.dart';
import '../../core/money.dart';
import '../../core/session.dart';
import '../../models/customer.dart';
import '../../models/shipping_method.dart';
import '../../services/lookup_service.dart';
import '../../services/services.dart';
import '../../state/customer_refresh.dart';
import '../../state/order_draft.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/step_flow.dart';
import '../items_entry_screen.dart';
import '../../widgets/items_total.dart';
import '../../widgets/line_invoice_date.dart';
import '../../widgets/quantity_dialog.dart';
import '../../widgets/warehouse_sheet.dart';

class CustomerPlaceOrderScreen extends StatefulWidget {
  const CustomerPlaceOrderScreen({super.key});

  @override
  State<CustomerPlaceOrderScreen> createState() => _CustomerPlaceOrderScreenState();
}

class _CustomerPlaceOrderScreenState extends State<CustomerPlaceOrderScreen> {
  Customer? _customer;
  Object? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadCustomer());
  }

  Future<void> _loadCustomer() async {
    final customerId = context.read<Session>().customerId;
    if (customerId == null) return;
    try {
      final customer = await context.read<Services>().customers.getById(customerId);
      if (mounted) setState(() => _customer = customer);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('New Order')),
        body: EmptyState(
          icon: Icons.error_outline,
          message: 'Could not load your account',
          subtitle: _error.toString(),
        ),
      );
    }
    if (_customer == null) {
      return const Scaffold(body: LoadingView(label: 'Loading your account…'));
    }
    return ChangeNotifierProvider<OrderDraft>(
      create: (ctx) => OrderDraft(ctx.read<Services>().orders)..setCustomer(_customer!),
      child: const _OrderFlow(),
    );
  }
}

enum _Step { items, receive, review }

class _OrderFlow extends StatefulWidget {
  const _OrderFlow();

  @override
  State<_OrderFlow> createState() => _OrderFlowState();
}

class _OrderFlowState extends State<_OrderFlow> {
  _Step _step = _Step.items;
  List<LookupOption> _warehouses = const [];
  List<LookupOption> _shipTos = const [];
  bool _loadingOptions = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  Future<void> _loadOptions() async {
    final lookups = context.read<Services>().lookups;
    final customerId = context.read<OrderDraft>().customer?.customerId;
    try {
      _warehouses = await lookups.warehouses();
    } catch (_) {}
    if (customerId != null) {
      try {
        _shipTos = await lookups.shipTos(customerId);
      } catch (_) {}
    }
    if (mounted) setState(() => _loadingOptions = false);
  }

  String? get _deliveryWarehouse {
    final ids = _warehouses.map((w) => w.id).toSet();
    final configured = AppConfig.instance.deliveryWarehouseId;
    if (ids.contains(configured)) return configured;
    final own = context.read<OrderDraft>().customer?.warehouseId;
    return ids.contains(own) ? own : null;
  }

  String _mainAddress(Customer? c) {
    final parts = [c?.customerAddress1, c?.customerCity].map((v) => v?.trim() ?? '').where((v) => v.isNotEmpty);
    return parts.isEmpty ? 'The address on your account' : parts.join(', ');
  }

  String? _blockerFor(_Step step, OrderDraft draft) {
    switch (step) {
      case _Step.items:
        if (draft.order.details.isEmpty) return 'Add at least one item to continue.';
        if (draft.unpricedLines.isNotEmpty) {
          return 'Some items have no price yet. Swipe them left to remove them.';
        }
        return null;
      case _Step.receive:
        final method = draft.shippingMethod;
        if (method == null) return 'Choose pickup or door delivery.';
        if (draft.order.warehouseId == null) {
          return method.delivers
              ? 'Door delivery isn\'t available for your account yet — choose pickup.'
              : 'Choose where you\'ll collect your order.';
        }
        return null;
      case _Step.review:
        return null;
    }
  }

  bool _canOpen(_Step step, OrderDraft draft) =>
      _Step.values.takeWhile((s) => s.index < step.index).every((s) => _blockerFor(s, draft) == null);

  void _goTo(_Step step) {
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    setState(() => _step = step);
  }

  void _continue(OrderDraft draft) {
    if (_blockerFor(_step, draft) != null) return;
    if (_step == _Step.review) {
      _submit(draft);
    } else {
      _goTo(_Step.values[_step.index + 1]);
    }
  }

  void _chooseMethod(OrderDraft draft, ShippingMethod method) {
    HapticFeedback.selectionClick();
    final keepWarehouse = draft.shippingMethod == method;
    draft.setShippingMethod(method);
    if (method.delivers) {
      draft.setWarehouse(_deliveryWarehouse);
    } else if (!keepWarehouse) {
      draft.setWarehouse(_warehouses.length == 1 ? _warehouses.first.id : null);
    }
  }

  Future<void> _pickWarehouse() async {
    final draft = context.read<OrderDraft>();
    final id = await chooseWarehouse(context, _warehouses);
    if (id != null && mounted) draft.setWarehouse(id);
  }

  Future<void> _submit(OrderDraft draft) async {
    setState(() => _submitting = true);
    try {
      draft.prepareForSave();
      final number = await context.read<Services>().orders.create(draft.order);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      CustomerRefresh.instance.changed();
      showApiSuccess(context, 'Order $number placed — we\'ll confirm it shortly');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _continueLabel() => switch (_step) {
        _Step.items => 'Continue to receiving',
        _Step.receive => 'Review order',
        _Step.review => 'Place order',
      };

  @override
  Widget build(BuildContext context) {
    final draft = context.watch<OrderDraft>();
    return PopScope(
      canPop: _step == _Step.items,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(_Step.values[_step.index - 1]);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('New Order'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(64),
            child: StepHeader(
              labels: const ['Items', 'Receive', 'Review'],
              current: _step.index,
              isDone: (i) => i < _step.index && _blockerFor(_Step.values[i], draft) == null,
              canOpen: (i) => _canOpen(_Step.values[i], draft),
              onTap: (i) => _goTo(_Step.values[i]),
            ),
          ),
        ),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(begin: const Offset(0.04, 0), end: Offset.zero).animate(animation),
              child: child,
            ),
          ),
          child: KeyedSubtree(key: ValueKey(_step), child: _body(draft)),
        ),
        bottomNavigationBar: StepBar(
          blocker: _blockerFor(_step, draft),
          continueLabel: _continueLabel(),
          showBack: _step != _Step.items,
          busy: _submitting,
          isFinal: _step == _Step.review,
          onBack: () => _goTo(_Step.values[_step.index - 1]),
          onContinue: () => _continue(draft),
          fixLabel: 'Choose warehouse',
          onFix: _step == _Step.receive &&
                  draft.shippingMethod == ShippingMethod.localPickup &&
                  draft.order.warehouseId == null &&
                  _warehouses.isNotEmpty
              ? _pickWarehouse
              : null,
        ),
      ),
    );
  }

  Widget _body(OrderDraft draft) => switch (_step) {
        _Step.items => _itemsStep(draft),
        _Step.receive => _receiveStep(draft),
        _Step.review => _reviewStep(draft),
      };

  void _openCatalogue(OrderDraft draft) {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(value: draft, child: const ItemsEntryScreen()),
    ));
  }

  Widget _itemsStep(OrderDraft draft) {
    final lines = draft.order.details;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 0),
          child: HintBanner(
            dense: true,
            message: lines.isEmpty
                ? 'Browse the catalogue and tap what you need.'
                : 'Adjust quantities with − and +. Swipe an item left to remove it.',
          ),
        ),
        Expanded(
          child: lines.isEmpty
              ? const EmptyState(
                  icon: Icons.shopping_cart_outlined,
                  message: 'Your order is empty',
                  subtitle: 'Tap Browse catalogue below to add items',
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: Gap.sm),
                  itemCount: lines.length,
                  itemBuilder: (context, index) {
                    final line = lines[index];
                    final unpriced = (line.itemUnitPrice ?? 0) <= 0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: Gap.sm),
                      child: Dismissible(
                        key: ObjectKey(line),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          decoration: BoxDecoration(
                            color: scheme.errorContainer,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(horizontal: Gap.lg),
                          child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
                        ),
                        onDismissed: (_) {
                          HapticFeedback.mediumImpact();
                          draft.removeLine(index);
                        },
                        child: ModernCard(
                          padding: const EdgeInsets.all(Gap.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(line.description ?? line.itemId ?? 'Unknown item',
                                            style: Theme.of(context).textTheme.titleMedium),
                                        Text(
                                          unpriced ? 'Price not available' : '${naira(line.itemUnitPrice)} each',
                                          style: unpriced ? TextStyle(color: scheme.error) : null,
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Less',
                                    icon: const Icon(Icons.remove),
                                    onPressed: () =>
                                        draft.updateLineQty(index, (line.orderQty - 1).clamp(1, double.infinity)),
                                  ),
                                  TappableQuantity(
                                    quantity: line.orderQty,
                                    itemName: line.description ?? line.itemId,
                                    onChanged: (q) => draft.updateLineQty(index, q),
                                  ),
                                  IconButton(
                                    tooltip: 'More',
                                    icon: const Icon(Icons.add),
                                    onPressed: () => draft.updateLineQty(index, line.orderQty + 1),
                                  ),
                                ],
                              ),
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  LineInvoiceDateButton(
                                    date: line.invoicedDate,
                                    onChanged: (d) => draft.setLineInvoiceDate(index, d),
                                  ),
                                  TextButton.icon(
                                    icon: const Icon(Icons.copy_outlined, size: 18),
                                    label: const Text('Add again'),
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      draft.repeatLine(index);
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (lines.isNotEmpty) ItemsTotal(draft: draft),
              const SizedBox(height: Gap.sm),
              if (lines.isEmpty)
                FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  icon: const Icon(Icons.storefront_outlined),
                  label: const Text('Browse catalogue'),
                  onPressed: () => _openCatalogue(draft),
                )
              else
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                  icon: const Icon(Icons.add),
                  label: const Text('Add more items'),
                  onPressed: () => _openCatalogue(draft),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _optionTile({required bool selected, required String title, String? subtitle, required VoidCallback onTap}) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      selected: selected,
      contentPadding: const EdgeInsets.symmetric(horizontal: Gap.sm),
      leading: Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
          color: selected ? scheme.primary : scheme.outline),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
    );
  }

  Widget _receiveStep(OrderDraft draft) {
    final theme = Theme.of(context);
    final method = draft.shippingMethod;
    final delivery = _deliveryWarehouse;
    if (_loadingOptions) return const LoadingView(label: 'Loading pickup and delivery options…');

    return ListView(
      padding: const EdgeInsets.all(Gap.md),
      children: [
        Text('How do you want to receive your order?',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: Gap.sm),
        ChoiceCard(
          selected: method == ShippingMethod.localPickup,
          icon: ShippingMethod.localPickup.icon,
          title: 'Pick up',
          description: 'Collect it yourself from one of our locations.',
          onTap: () => _chooseMethod(draft, ShippingMethod.localPickup),
        ),
        const SizedBox(height: Gap.sm),
        ChoiceCard(
          selected: method == ShippingMethod.doorDelivery,
          icon: ShippingMethod.doorDelivery.icon,
          title: 'Door delivery',
          description: delivery == null ? 'Not available for your account yet.' : 'We bring it to your address.',
          onTap: () => _chooseMethod(draft, ShippingMethod.doorDelivery),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: method == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: Gap.lg),
                  child: method.delivers ? _deliveryOptions(draft, delivery) : _pickupOptions(draft),
                ),
        ),
      ],
    );
  }

  Widget _pickupOptions(OrderDraft draft) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Where will you collect it?', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: Gap.xs),
        if (_warehouses.isEmpty)
          const HintBanner(
            tone: HintTone.warning,
            message: 'No pickup locations are available right now. Please contact us.',
          )
        else
          ModernCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final w in _warehouses)
                  _optionTile(
                    selected: draft.order.warehouseId == w.id,
                    title: w.label,
                    subtitle: w.detail ?? 'Address not on file — ask us for directions',
                    onTap: () => draft.setWarehouse(w.id),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _deliveryOptions(OrderDraft draft, String? delivery) {
    final theme = Theme.of(context);
    if (delivery == null) {
      return const HintBanner(
        tone: HintTone.warning,
        title: 'Door delivery isn\'t available yet',
        message: 'We haven\'t set up delivery for your account. Please choose Pick up, or contact us to arrange delivery.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Where should we deliver?', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: Gap.xs),
        ModernCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _optionTile(
                selected: draft.order.shipToId == null,
                title: 'My main address',
                subtitle: _mainAddress(draft.customer),
                onTap: () => draft.setShipTo(null),
              ),
              for (final s in _shipTos)
                _optionTile(
                  selected: draft.order.shipToId == s.id,
                  title: s.label,
                  subtitle: s.detail ?? s.id,
                  onTap: () => draft.setShipTo(s.id),
                ),
            ],
          ),
        ),
      ],
    );
  }

  String _receivingSummary(OrderDraft draft) {
    final method = draft.shippingMethod;
    if (method == null) return '—';
    if (method.delivers) {
      final saved = _shipTos.where((s) => s.id == draft.order.shipToId).firstOrNull;
      return 'Door delivery to ${saved == null ? 'my main address · ${_mainAddress(draft.customer)}' : '${saved.label}${saved.detail == null ? '' : ' · ${saved.detail}'}'}';
    }
    final w = _warehouses.where((w) => w.id == draft.order.warehouseId).firstOrNull;
    return 'Pick up at ${w?.label ?? draft.order.warehouseId}${w?.detail == null ? '' : ' · ${w!.detail}'}';
  }

  Widget _reviewStep(OrderDraft draft) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final o = draft.order;

    Widget section(String title, _Step step, List<Widget> rows) => ModernCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(title,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700, color: scheme.onSurfaceVariant)),
                  ),
                  TextButton(onPressed: () => _goTo(step), child: const Text('Edit')),
                ],
              ),
              ...rows,
            ],
          ),
        );

    return ListView(
      padding: const EdgeInsets.all(Gap.md),
      children: [
        section('ITEMS', _Step.items, [
          for (final line in o.details)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.xs),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${line.orderQty.toStringAsFixed(0)} × ${line.description ?? line.itemId ?? ''}',
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        if (line.invoicedDate != null)
                          Text('Invoice date ${lineDate(line.invoicedDate!)}', style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                  Text(naira(line.lineTotal), style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
        ]),
        const SizedBox(height: Gap.sm),
        section('RECEIVING', _Step.receive, [
          Text(_receivingSummary(draft), style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: Gap.sm),
        ModernCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('TOTAL',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700, color: scheme.onSurfaceVariant)),
              const SizedBox(height: Gap.sm),
              TotalsRow('Items', draft.totalQty.toStringAsFixed(0)),
              if (draft.isComputing) const LinearProgressIndicator(),
              TotalsRow('Tax', naira(o.taxAmount ?? 0)),
              const Divider(),
              TotalsRow('Total', naira(o.total ?? draft.localSubTotal), emphasize: true),
            ],
          ),
        ),
        const SizedBox(height: Gap.md),
        HintBanner(
          title: 'What happens next',
          message: draft.shippingMethod?.delivers == true
              ? 'We\'ll confirm your order and prepare it for delivery. Track it under Orders, and pay from Payments if anything is due.'
              : 'We\'ll confirm your order and let you know when it\'s ready to collect. Track it under Orders, and pay from Payments if anything is due.',
        ),
      ],
    );
  }
}
