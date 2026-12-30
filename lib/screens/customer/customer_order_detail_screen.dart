import 'package:flutter/material.dart';
import '../../core/customer_guidance.dart';
import '../../core/money.dart';
import '../../models/bank_transfer.dart';
import '../../models/sales_order.dart';
import '../../models/shipping_method.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/line_invoice_date.dart';
import '../../widgets/step_flow.dart';

class CustomerOrderDetailScreen extends StatelessWidget {
  const CustomerOrderDetailScreen({super.key, required this.order, this.payment});
  final SalesOrder order;
  final BankTransfer? payment;

  @override
  Widget build(BuildContext context) {
    final showLineDates = hasOwnLineDates(order);
    return Scaffold(
      appBar: AppBar(title: Text(order.orderNumber ?? 'Order')),
      body: ListView(
        padding: const EdgeInsets.all(Gap.md),
        children: [
          ModernCard(
            padding: const EdgeInsets.all(Gap.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(order.orderNumber ?? '-', style: Theme.of(context).textTheme.titleLarge),
                    Chip(label: Text(CustomerGuidance.statusLine(order, payment))),
                  ],
                ),
                if (order.orderDate != null) ...[
                  const SizedBox(height: Gap.xs),
                  Text('Ordered ${order.orderDate!.toLocal().toString().split(' ').first}'),
                ],
                if (order.invoiceNumber case final invoice? when invoice.trim().isNotEmpty) ...[
                  const SizedBox(height: Gap.xs),
                  Text(
                    order.invoiceDate == null
                        ? 'Invoice $invoice'
                        : 'Invoice $invoice · ${order.invoiceDate!.toLocal().toString().split(' ').first}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
                if (ShippingMethod.fromId(order.shipMethodId) case final method?) ...[
                  const SizedBox(height: Gap.xs),
                  Row(
                    children: [
                      Icon(method.icon, size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      const SizedBox(width: Gap.xs),
                      Text(method.label),
                    ],
                  ),
                ],
                const SizedBox(height: Gap.md),
                StepHeader(
                  labels: CustomerGuidance.stages,
                  current: CustomerGuidance.stageOf(order),
                  isDone: (i) => i < CustomerGuidance.stageOf(order),
                  canOpen: (_) => false,
                  onTap: (_) {},
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.md),
          Builder(builder: (context) {
            final g = CustomerGuidance.forOrder(order, payment: payment);
            return HintBanner(tone: g.tone, title: g.title, message: g.message);
          }),
          const SizedBox(height: Gap.lg),
          Text('Items', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Gap.sm),
          if (order.details.isEmpty)
            const EmptyState(icon: Icons.inventory_2_outlined, message: 'No line items')
          else
            ...order.details.map((line) => Padding(
                  padding: const EdgeInsets.only(bottom: Gap.sm),
                  child: ModernCard(
                    padding: const EdgeInsets.all(Gap.md),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(line.description ?? line.itemId ?? 'Item',
                                  style: Theme.of(context).textTheme.titleMedium),
                              Text('Qty ${line.orderQty.toStringAsFixed(0)} × ${naira(line.itemUnitPrice ?? 0)}'),
                              if (showLineDates && line.invoicedDate != null)
                                Text('Invoice date ${lineDate(line.invoicedDate!)}'),
                            ],
                          ),
                        ),
                        Text(naira(line.total ?? line.lineTotal)),
                      ],
                    ),
                  ),
                )),
          const SizedBox(height: Gap.lg),
          Text('Summary', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Gap.sm),
          TotalsRow('Sub Total', naira(order.subtotal ?? 0)),
          TotalsRow('Tax', naira(order.taxAmount ?? 0)),
          const Divider(),
          TotalsRow('Total', naira(order.total ?? 0), emphasize: true),
        ],
      ),
    );
  }
}
