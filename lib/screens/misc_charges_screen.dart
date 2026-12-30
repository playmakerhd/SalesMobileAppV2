import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../models/item.dart';
import '../models/misc_charge.dart';
import '../models/order_detail.dart';
import '../state/order_draft.dart';
import '../theme/app_theme.dart';

class MiscChargesScreen extends StatefulWidget {
  const MiscChargesScreen({super.key, this.contextItem});

  final InventoryItem? contextItem;

  @override
  State<MiscChargesScreen> createState() => _MiscChargesScreenState();
}

class _MiscChargesScreenState extends State<MiscChargesScreen> {
  final Map<String, TextEditingController> _amountCtrls = {
    for (final c in MiscChargeType.all) c.code: TextEditingController(text: '0.00'),
  };

  @override
  void dispose() {
    for (final c in _amountCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _apply() {
    final draft = context.read<OrderDraft>();
    for (final charge in MiscChargeType.all) {
      final amount = double.tryParse(_amountCtrls[charge.code]!.text) ?? 0;
      if (amount <= 0) continue;
      draft.addLine(OrderDetailLine(
        itemId: charge.code,
        description: charge.label,
        orderQty: 1,
        itemUnitPrice: amount,
        taxable: charge.taxable,
      ));
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Miscellaneous charges')),
      body: ListView(
        padding: const EdgeInsets.all(Gap.md),
        children: [
          if (widget.contextItem != null) ...[
            _SelectedItemBanner(item: widget.contextItem!),
            const SizedBox(height: Gap.sm),
          ],
          Banner1(
            message:
                'These charge codes are not yet backed by a live lookup endpoint (API gap — see IMPLEMENTATION.md).',
          ),
          const SizedBox(height: Gap.md),
          for (final charge in MiscChargeType.all)
            Card(
              margin: const EdgeInsets.only(bottom: Gap.sm),
              child: Padding(
                padding: const EdgeInsets.all(Gap.md),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(charge.code, style: Theme.of(context).textTheme.labelLarge),
                          Text(charge.label),
                          Text(
                            charge.taxable ? 'Taxable' : 'Non-taxable',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: Theme.of(context).colorScheme.outline),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 100,
                      child: TextFormField(
                        controller: _amountCtrls[charge.code],
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        textAlign: TextAlign.right,
                        decoration: InputDecoration(
                          prefixText: context.watch<AppConfig>().currencySymbol,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Gap.md),
          child: FilledButton(onPressed: _apply, child: const Text('Apply Charges')),
        ),
      ),
    );
  }
}

class _SelectedItemBanner extends StatelessWidget {
  const _SelectedItemBanner({required this.item});
  final InventoryItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(Gap.sm),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(children: [
        Icon(Icons.inventory_2_outlined, size: 18, color: scheme.primary),
        const SizedBox(width: Gap.sm),
        Expanded(
          child: Text(
            'Applying to: ${item.description ?? item.itemId}',
            style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ]),
    );
  }
}

class Banner1 extends StatelessWidget {
  const Banner1({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(Gap.sm),
      decoration: BoxDecoration(
        color: scheme.errorContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(children: [
        Icon(Icons.info_outline, size: 18, color: scheme.error),
        const SizedBox(width: Gap.sm),
        Expanded(child: Text(message, style: Theme.of(context).textTheme.bodySmall)),
      ]),
    );
  }
}
