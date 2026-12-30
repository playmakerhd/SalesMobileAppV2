import 'package:flutter/material.dart';
import '../core/money.dart';
import '../state/order_draft.dart';
import '../theme/app_theme.dart';

class ItemsTotal extends StatelessWidget {
  const ItemsTotal({super.key, required this.draft});
  final OrderDraft draft;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleMedium;
    return Row(
      children: [
        Expanded(child: Text('Items total (qty ${draft.totalQty.toStringAsFixed(0)})', style: style)),
        const SizedBox(width: Gap.sm),
        Text(naira(draft.localSubTotal), style: style?.copyWith(fontWeight: FontWeight.w700)),
      ],
    );
  }
}
