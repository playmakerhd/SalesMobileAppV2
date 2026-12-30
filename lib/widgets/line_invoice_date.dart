import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/sales_order.dart';

String lineDate(DateTime date) => DateFormat('d MMM yyyy').format(date);

bool hasOwnLineDates(SalesOrder order) => order.details.any(
    (l) => l.invoicedDate != null && !DateUtils.isSameDay(l.invoicedDate, order.orderDate));

class LineInvoiceDateButton extends StatelessWidget {
  const LineInvoiceDateButton({super.key, required this.date, required this.onChanged});
  final DateTime? date;
  final ValueChanged<DateTime> onChanged;

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: date ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 5, 12, 31),
      helpText: 'Invoice date for this line',
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
        icon: const Icon(Icons.event_outlined, size: 18),
        label: Text(date == null ? 'Set invoice date' : 'Invoice date: ${lineDate(date!)}'),
        onPressed: () => _pick(context),
      );
}
