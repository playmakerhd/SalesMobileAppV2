import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../core/api_exception.dart';
import '../core/session.dart';
import '../models/customer.dart';
import '../models/field_tracking.dart';
import '../models/order_detail.dart';
import '../models/sales_order.dart';
import '../models/shipping_method.dart';
import '../services/lookup_service.dart';
import '../services/services.dart';
import '../state/order_draft.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/step_flow.dart';
import 'customer_entry_screen.dart';
import 'items_entry_screen.dart';
import 'misc_charges_screen.dart';
import 'sales_workflow_screen.dart';
import '../widgets/items_total.dart';
import '../widgets/line_invoice_date.dart';
import '../widgets/quantity_dialog.dart';
import '../widgets/warehouse_sheet.dart';

class NewSalesScreen extends StatelessWidget {
  const NewSalesScreen({super.key, this.initialCustomer});
  final Customer? initialCustomer;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<OrderDraft>(
      create: (ctx) {
        final draft = OrderDraft(ctx.read<Services>().orders);
        if (initialCustomer != null) draft.setCustomer(initialCustomer!);
        return draft;
      },
      child: const _NewSalesBody(),
    );
  }
}

class _NewSalesBody extends StatefulWidget {
  const _NewSalesBody();

  @override
  State<_NewSalesBody> createState() => _NewSalesBodyState();
}

class _Lookups {
  List<LookupOption> warehouses = [];
  List<LookupOption> approvers = [];
  List<LookupOption> shipTos = [];
  bool loading = true;
  String? error;
}

class _NewSalesBodyState extends State<_NewSalesBody> {
  final _scanCtrl = TextEditingController();
  final _lookups = _Lookups();
  bool _saving = false;
  late SaleStep _step;
  String? _shipTosFor;

  @override
  void initState() {
    super.initState();
    _step = context.read<OrderDraft>().customer == null ? SaleStep.customer : SaleStep.items;
    _loadLookups();
  }

  @override
  void dispose() {
    _scanCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadLookups() async {
    final lookups = context.read<Services>().lookups;
    Future<List<LookupOption>> load(Future<List<LookupOption>> request) async {
      try {
        return await request;
      } catch (e) {
        _lookups.error = e is ApiException ? e.message : e.toString();
        return const [];
      }
    }

    final results = await Future.wait([load(lookups.warehouses()), load(lookups.quoteApprovers())]);
    _lookups.warehouses = results[0];
    _lookups.approvers = results[1];
    if (!mounted) return;
    setState(() => _lookups.loading = false);
    _applyDefaults();
    _loadShipTos();
  }

  Future<void> _loadShipTos() async {
    final customerId = context.read<OrderDraft>().customer?.customerId;
    if (customerId == null || customerId == _shipTosFor) return;
    _shipTosFor = customerId;
    try {
      final list = await context.read<Services>().lookups.shipTos(customerId);
      if (mounted && _shipTosFor == customerId) setState(() => _lookups.shipTos = list);
    } catch (_) {
      if (mounted) setState(() => _lookups.shipTos = []);
    }
  }

  void _applyDefaults() {
    final draft = context.read<OrderDraft>();
    final ids = _lookups.warehouses.map((w) => w.id).toSet();
    final current = draft.order.warehouseId;
    if (current == null || !ids.contains(current)) {
      final customerWh = draft.customer?.warehouseId;
      draft.setWarehouse(ids.contains(customerWh)
          ? customerWh
          : (_lookups.warehouses.length == 1 ? _lookups.warehouses.first.id : null));
    }
    if (draft.isQuote && (draft.order.approvedBy == null || draft.order.approvedBy!.isEmpty)) {
      final me = context.read<Session>().username?.toLowerCase() ?? '';
      final mine = _lookups.approvers
          .where((a) => me == a.id.toLowerCase() || me.endsWith('_${a.id.toLowerCase()}'))
          .firstOrNull;
      draft.setApprover(mine?.id ?? (_lookups.approvers.length == 1 ? _lookups.approvers.first.id : null));
    }
  }

  Future<void> _scan(String upc) async {
    if (upc.trim().isEmpty) return;
    try {
      final item = await context.read<Services>().items.byUpc(upc.trim());
      if (item == null) {
        if (mounted) {
          showApiError(context, ApiException('No item matches that code. Try Add Item to search by name.'));
        }
        return;
      }
      if (!mounted) return;
      context.read<OrderDraft>().addLine(OrderDetailLine(
            itemId: item.itemId,
            description: item.description,
            itemUnitPrice: item.unitPrice,
            orderQty: 1,
          ));
      HapticFeedback.lightImpact();
      _scanCtrl.clear();
    } catch (e) {
      if (mounted) showApiError(context, e);
    }
  }

  void _pickCustomer() {
    final draft = context.read<OrderDraft>();
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => CustomerEntryScreen(onSelect: (c) {
        draft.setCustomer(c);
        _applyDefaults();
        _loadShipTos();
      }),
    ));
  }

  void _goToStep(SaleStep step) {
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    setState(() => _step = step);
  }

  bool _canOpen(SaleStep step) {
    final draft = context.read<OrderDraft>();
    return SaleStep.values.takeWhile((s) => s.index < step.index).every((s) => draft.blockerFor(s) == null);
  }

  Future<void> _chooseWarehouse() async {
    final draft = context.read<OrderDraft>();
    final id = await chooseWarehouse(context, _lookups.warehouses);
    if (id != null && mounted) draft.setWarehouse(id);
  }

  void _continue() {
    final draft = context.read<OrderDraft>();
    if (draft.blockerFor(_step) != null) return;
    if (_step == SaleStep.review) {
      _save();
    } else {
      _goToStep(SaleStep.values[_step.index + 1]);
    }
  }

  void _back() => _goToStep(SaleStep.values[_step.index - 1]);

  void _setDocType(SalesDocType t) {
    final draft = context.read<OrderDraft>();
    draft.setDocType(t);
    if (t == SalesDocType.order) {
      draft.setApprover(null);
    } else {
      _applyDefaults();
    }
  }

  Future<void> _save() async {
    final draft = context.read<OrderDraft>();
    final incomplete = draft.firstIncompleteStep;
    if (incomplete != null) {
      showApiError(context, ApiException(draft.blockerFor(incomplete)!));
      _goToStep(incomplete);
      return;
    }
    setState(() => _saving = true);
    try {
      draft.prepareForSave();
      final services = context.read<Services>();
      final number = await services.orders.create(draft.order);
      services.tracking.recordVisitInBackground(
        type: draft.isQuote ? FieldVisitType.quote : FieldVisitType.order,
        customerId: draft.customer!.customerId!,
        documentNumber: number,
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      showApiSuccess(context, '${draft.isQuote ? 'Quotation' : 'Order'} $number saved');
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => SalesWorkflowScreen(
          docType: draft.order.docType,
          number: number,
          customerId: draft.customer!.customerId!,
          customerName: draft.customer!.name,
          warehouseId: draft.order.warehouseId,
          shippingMethod: draft.shippingMethod,
        ),
      ));
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _continueLabel(OrderDraft draft) => switch (_step) {
        SaleStep.customer => 'Continue to items',
        SaleStep.items => 'Continue to delivery',
        SaleStep.delivery => 'Review ${draft.docLabel}',
        SaleStep.review => draft.isQuote ? 'Save quotation' : 'Save order',
      };

  @override
  Widget build(BuildContext context) {
    final draft = context.watch<OrderDraft>();
    final blocker = draft.blockerFor(_step);

    return PopScope(
      canPop: _step == SaleStep.customer,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              const Text('New sale'),
              const SizedBox(width: Gap.sm),
              DocTypeBadge(isQuote: draft.isQuote),
            ],
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(64),
            child: StepHeader(
              labels: const ['Customer', 'Items', 'Delivery', 'Review'],
              current: _step.index,
              isDone: (i) => draft.blockerFor(SaleStep.values[i]) == null && i < _step.index,
              canOpen: (i) => _canOpen(SaleStep.values[i]),
              onTap: (i) => _goToStep(SaleStep.values[i]),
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
          child: KeyedSubtree(key: ValueKey(_step), child: _stepBody(draft)),
        ),
        bottomNavigationBar: StepBar(
          blocker: blocker,
          continueLabel: _continueLabel(draft),
          showBack: _step != SaleStep.customer,
          busy: _saving,
          isFinal: _step == SaleStep.review,
          onBack: _back,
          onContinue: _continue,
          fixLabel: 'Choose warehouse',
          onFix: _step == SaleStep.delivery &&
                  (draft.order.warehouseId ?? '').isEmpty &&
                  _lookups.warehouses.isNotEmpty
              ? _chooseWarehouse
              : null,
        ),
      ),
    );
  }

  Widget _stepBody(OrderDraft draft) {
    switch (_step) {
      case SaleStep.customer:
        return _CustomerStep(onPickCustomer: _pickCustomer, onDocType: _setDocType);
      case SaleStep.items:
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 0),
              child: TextField(
                controller: _scanCtrl,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.qr_code_scanner),
                  labelText: 'Scan or type a barcode',
                ),
                onSubmitted: _scan,
              ),
            ),
            const Expanded(child: _ItemsTab()),
          ],
        );
      case SaleStep.delivery:
        return _DocDetailsTab(
          lookups: _lookups,
          onRetry: () {
            setState(() {
              _lookups.loading = true;
              _lookups.error = null;
            });
            _loadLookups();
          },
        );
      case SaleStep.review:
        return _ReviewStep(lookups: _lookups, onEdit: _goToStep);
    }
  }
}

class _CustomerStep extends StatelessWidget {
  const _CustomerStep({required this.onPickCustomer, required this.onDocType});
  final VoidCallback onPickCustomer;
  final ValueChanged<SalesDocType> onDocType;

  @override
  Widget build(BuildContext context) {
    final draft = context.watch<OrderDraft>();
    final customer = draft.customer;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final address = [customer?.customerAddress1, customer?.customerCity]
        .where((s) => s != null && s.trim().isNotEmpty)
        .join(', ');

    return ListView(
      padding: const EdgeInsets.all(Gap.md),
      children: [
        Text('Who is buying?', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: Gap.sm),
        ModernCard(
          onTap: onPickCustomer,
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: customer == null ? scheme.surfaceContainerHighest : scheme.primaryContainer,
                child: Icon(customer == null ? Icons.person_add_alt_1 : Icons.person,
                    color: customer == null ? scheme.onSurfaceVariant : scheme.onPrimaryContainer),
              ),
              const SizedBox(width: Gap.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(customer?.name ?? customer?.customerId ?? 'Choose customer',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(
                      customer == null
                          ? 'Search by name or account number'
                          : [customer.customerId, if (address.isNotEmpty) address].whereType<String>().join(' · '),
                      style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Text(customer == null ? 'Choose' : 'Change',
                  style: theme.textTheme.labelLarge?.copyWith(color: scheme.primary)),
            ],
          ),
        ),
        const SizedBox(height: Gap.lg),
        Text('What are you creating?', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: Gap.sm),
        ChoiceCard(
          selected: !draft.isQuote,
          icon: Icons.shopping_bag_outlined,
          title: 'Order',
          description: 'The customer is buying now. Stock is reserved when you book it, '
              'then it\'s picked, invoiced and paid.',
          onTap: () => onDocType(SalesDocType.order),
        ),
        const SizedBox(height: Gap.sm),
        ChoiceCard(
          selected: draft.isQuote,
          icon: Icons.request_quote_outlined,
          title: 'Quotation',
          description: 'A price offer for the customer to consider. Nothing is reserved or '
              'charged; it needs approval and becomes an order once accepted.',
          onTap: () => onDocType(SalesDocType.quotation),
        ),
      ],
    );
  }
}

class _ItemsTab extends StatelessWidget {
  const _ItemsTab();

  @override
  Widget build(BuildContext context) {
    final draft = context.watch<OrderDraft>();
    final lines = draft.order.details;
    final currencySymbol = context.watch<AppConfig>().currencySymbol;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      children: [
        Expanded(
          child: lines.isEmpty
              ? const EmptyState(
                  icon: Icons.shopping_cart_outlined,
                  message: 'No items yet',
                  subtitle: 'Tap Add Item to search the catalogue, or scan a barcode above',
                )
              : ListView.builder(
                  itemCount: lines.length,
                  padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: Gap.sm),
                  itemBuilder: (context, index) {
                    final line = lines[index];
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
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(Icons.shopping_bag_outlined, color: scheme.primary, size: 20),
                                  ),
                                  const SizedBox(width: Gap.md),

                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          line.description ?? line.itemId ?? 'Unknown Item',
                                          style: theme.textTheme.titleMedium?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'ID: ${line.itemId ?? "N/A"}',
                                          style: theme.textTheme.bodyMedium?.copyWith(
                                            color: scheme.outline,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          (line.itemUnitPrice ?? 0) <= 0
                                              ? 'No price set — remove or get it priced'
                                              : '$currencySymbol${line.itemUnitPrice!.toStringAsFixed(2)} each',
                                          style: theme.textTheme.bodyMedium?.copyWith(
                                            color: (line.itemUnitPrice ?? 0) <= 0 ? scheme.error : scheme.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  const SizedBox(width: Gap.sm),

                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '$currencySymbol${((line.itemUnitPrice ?? 0) * line.orderQty).toStringAsFixed(2)}',
                                        style: theme.textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: Gap.xs),
                                      Container(
                                        decoration: BoxDecoration(
                                          color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                              padding: EdgeInsets.zero,
                                              icon: Icon(Icons.remove, size: 16, color: scheme.onSurfaceVariant),
                                              onPressed: () {
                                                HapticFeedback.lightImpact();
                                                draft.updateLineQty(
                                                    index, (line.orderQty - 1).clamp(1, double.infinity));
                                              },
                                            ),
                                            TappableQuantity(
                                              quantity: line.orderQty,
                                              itemName: line.description ?? line.itemId,
                                              onChanged: (q) => draft.updateLineQty(index, q),
                                              style: theme.textTheme.titleMedium?.copyWith(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            IconButton(
                                              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                              padding: EdgeInsets.zero,
                                              icon: Icon(Icons.add, size: 16, color: scheme.onSurfaceVariant),
                                              onPressed: () {
                                                HapticFeedback.lightImpact();
                                                draft.updateLineQty(index, line.orderQty + 1);
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: Gap.xs),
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
        if (lines.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, 0),
            child: ItemsTotal(draft: draft),
          ),
        Padding(
          padding: const EdgeInsets.all(Gap.md),
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
            icon: const Icon(Icons.add),
            label: const Text('Add Item'),
            onPressed: () {
              HapticFeedback.lightImpact();
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => ChangeNotifierProvider.value(
                  value: draft,
                  child: const ItemsEntryScreen(),
                ),
              ));
            },
          ),
        ),
      ],
    );
  }
}

class _DocDetailsTab extends StatelessWidget {
  const _DocDetailsTab({required this.lookups, required this.onRetry});
  final _Lookups lookups;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final draft = context.watch<OrderDraft>();
    final order = draft.order;
    if (lookups.loading) return const LoadingView(label: 'Loading warehouses…');

    String? valid(String? v, List<LookupOption> opts) => opts.any((o) => o.id == v) ? v : null;

    return ListView(
      padding: const EdgeInsets.all(Gap.md),
      children: [
        if (lookups.error != null && (lookups.warehouses.isEmpty || draft.isQuote)) ...[
          HintBanner(
            tone: HintTone.error,
            title: 'Couldn\'t load the pick lists',
            message: lookups.error!,
            action: OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ),
          const SizedBox(height: Gap.md),
        ],
        if (lookups.error == null && lookups.warehouses.isEmpty) ...[
          HintBanner(
            tone: HintTone.warning,
            title: 'No warehouses found',
            message: 'Ask the back office to set up a warehouse, then try again.',
            action: OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ),
          const SizedBox(height: Gap.md),
        ],
        DropdownButtonFormField<String>(
          initialValue: valid(order.warehouseId, lookups.warehouses),
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Warehouse *',
            helperText: 'Stock is reserved and picked from here',
          ),
          items: lookups.warehouses
              .map((w) => DropdownMenuItem(value: w.id, child: Text(w.display, overflow: TextOverflow.ellipsis)))
              .toList(),
          onChanged: draft.setWarehouse,
        ),
        const SizedBox(height: Gap.lg),
        Text('How will the customer get the goods?',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: Gap.sm),
        ChoiceCard(
          selected: draft.shippingMethod == ShippingMethod.localPickup,
          icon: ShippingMethod.localPickup.icon,
          title: ShippingMethod.localPickup.label,
          description: order.warehouseId == null
              ? 'The customer collects the goods from the warehouse.'
              : 'The customer collects the goods from '
                  '${lookups.warehouses.where((w) => w.id == order.warehouseId).firstOrNull?.label ?? order.warehouseId}.',
          onTap: () => draft.setShippingMethod(ShippingMethod.localPickup),
        ),
        const SizedBox(height: Gap.sm),
        ChoiceCard(
          selected: draft.shippingMethod == ShippingMethod.doorDelivery,
          icon: ShippingMethod.doorDelivery.icon,
          title: ShippingMethod.doorDelivery.label,
          description: 'We deliver the goods to the customer\'s address.',
          onTap: () => draft.setShippingMethod(ShippingMethod.doorDelivery),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: draft.shippingMethod?.delivers == true
              ? Padding(
                  padding: const EdgeInsets.only(top: Gap.md),
                  child: DropdownButtonFormField<String?>(
                    initialValue: valid(order.shipToId, lookups.shipTos),
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Deliver to',
                      helperText: lookups.shipTos.isEmpty
                          ? 'No saved delivery addresses for this customer — their main address is used'
                          : 'Pick a saved address, or use their main address',
                      helperMaxLines: 2,
                    ),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('Customer\'s main address')),
                      ...lookups.shipTos.map((s) => DropdownMenuItem<String?>(
                          value: s.id, child: Text(s.display, overflow: TextOverflow.ellipsis))),
                    ],
                    onChanged: draft.customer == null ? null : draft.setShipTo,
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        if (draft.isQuote) ...[
          const SizedBox(height: Gap.md),
          DropdownButtonFormField<String>(
            initialValue: valid(order.approvedBy, lookups.approvers),
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Approver *',
              helperText: 'Approves the quotation before it can become an order',
            ),
            items: lookups.approvers
                .map((a) => DropdownMenuItem(value: a.id, child: Text(a.display, overflow: TextOverflow.ellipsis)))
                .toList(),
            onChanged: draft.setApprover,
          ),
        ],
        const SizedBox(height: Gap.md),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.receipt_long_outlined),
          title: const Text('Miscellaneous charges'),
          subtitle: const Text('Freight, handling and other extras'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value: draft,
              child: const MiscChargesScreen(),
            ),
          )),
        ),
        const SizedBox(height: Gap.sm),
        const HintBanner(
          message: 'How the customer pays is chosen when you take payment, after the invoice is created.',
        ),
      ],
    );
  }
}

class _ReviewStep extends StatelessWidget {
  const _ReviewStep({required this.lookups, required this.onEdit});
  final _Lookups lookups;
  final ValueChanged<SaleStep> onEdit;

  String? _label(List<LookupOption> options, String? id) {
    if (id == null) return null;
    return options.where((o) => o.id == id).firstOrNull?.display ?? id;
  }

  @override
  Widget build(BuildContext context) {
    final draft = context.watch<OrderDraft>();
    final o = draft.order;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final symbol = context.watch<AppConfig>().currencySymbol;
    String money(double v) => '$symbol${v.toStringAsFixed(2)}';

    Widget section(String title, SaleStep step, List<Widget> rows) => ModernCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(title,
                        style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700, color: scheme.onSurfaceVariant)),
                  ),
                  TextButton(onPressed: () => onEdit(step), child: const Text('Edit')),
                ],
              ),
              ...rows,
            ],
          ),
        );

    Widget fact(String label, String value) => Padding(
          padding: const EdgeInsets.only(bottom: Gap.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 110,
                child: Text(label, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
              ),
              Expanded(
                child: Text(value, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        );

    final approver = _label(lookups.approvers, o.approvedBy) ?? 'your approver';

    return ListView(
      padding: const EdgeInsets.all(Gap.md),
      children: [
        HintBanner(
          title: draft.isQuote ? 'This is a quotation, not an order' : 'This is an order',
          message: draft.isQuote
              ? 'Nothing is picked, invoiced or charged yet. After saving, $approver signs off the '
                  'prices internally. Share it with the customer, and when they agree, convert it '
                  'to an order.'
              : 'After saving you\'ll book it (this runs the customer\'s credit check), pick and pack '
                  'the goods, create the invoice, then take payment.',
        ),
        const SizedBox(height: Gap.sm),
        section('CUSTOMER', SaleStep.customer, [
          fact('Customer', draft.customer?.name ?? draft.customer?.customerId ?? '—'),
          fact('Type', draft.isQuote ? 'Quotation' : 'Order'),
        ]),
        const SizedBox(height: Gap.sm),
        section('ITEMS', SaleStep.items, [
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
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium),
                        if (line.invoicedDate != null)
                          Text('Invoice date ${lineDate(line.invoicedDate!)}',
                              style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  Text(money(line.lineTotal), style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
        ]),
        const SizedBox(height: Gap.sm),
        section('DELIVERY', SaleStep.delivery, [
          fact('Warehouse', _label(lookups.warehouses, o.warehouseId) ?? '—'),
          fact('Shipping', draft.shippingMethod?.label ?? '—'),
          if (draft.shippingMethod?.delivers == true)
            fact('Deliver to', _label(lookups.shipTos, o.shipToId) ?? "Customer's main address"),
          if (draft.isQuote) fact('Approver', _label(lookups.approvers, o.approvedBy) ?? '—'),
        ]),
        const SizedBox(height: Gap.sm),
        ModernCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('TOTALS',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700, color: scheme.onSurfaceVariant)),
              const SizedBox(height: Gap.sm),
              TotalsRow('Total qty', draft.totalQty.toStringAsFixed(0)),
              TotalsRow('Sub total', money(o.subtotal ?? draft.localSubTotal)),
              Row(
                children: [
                  const Expanded(child: Text('Discount')),
                  SizedBox(
                    width: 96,
                    child: TextFormField(
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textAlign: TextAlign.right,
                      decoration: const InputDecoration(suffixText: '%', isDense: true),
                      initialValue: (o.discountPers ?? 0) == 0 ? '' : o.discountPers.toString(),
                      onChanged: (v) => draft.setDiscountPercent(double.tryParse(v)),
                    ),
                  ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Calculate tax'),
                value: draft.calculateTax,
                onChanged: draft.setCalculateTax,
              ),
              if (draft.isComputing) const LinearProgressIndicator(),
              if (draft.computeError != null)
                Text('Live totals unavailable — showing an estimate.',
                    style: theme.textTheme.bodySmall?.copyWith(color: scheme.error)),
              TotalsRow('Tax', money(o.taxAmount ?? 0)),
              const Divider(),
              TotalsRow('Total', money(o.total ?? draft.localSubTotal), emphasize: true),
            ],
          ),
        ),
      ],
    );
  }
}
