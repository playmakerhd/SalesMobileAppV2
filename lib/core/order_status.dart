import '../models/sales_order.dart';

extension CustomerOrderStatus on SalesOrder {
  bool get onHold => posted != true && (orderTypeId ?? '').trim().toLowerCase() == 'hold';

  String get customerStatus {
    if (invoiced == true) return 'Invoiced';
    if (shipped == true) return 'Shipped';
    if (picked == true) return 'Packed';
    if (posted == true) return backordered == true ? 'Confirmed · awaiting stock' : 'Confirmed';
    if (onHold) return 'On hold · payment needed';
    final s = status?.trim();
    if (s == null || s.isEmpty || s.toLowerCase() == 'draft') return 'Submitted';
    return s;
  }

  bool get isOpenForCustomer => invoiced != true && shipped != true;
}

enum PaymentNeed { pay, inProgress, paid, coveredByBalance }

PaymentNeed paymentNeedFor(
  SalesOrder order, {
  required bool transferOpen,
  double? invoiceBalanceDue,
  double? accountBalance,
}) {
  if (transferOpen) return PaymentNeed.inProgress;
  if (order.invoiced != true) return PaymentNeed.pay;
  if (invoiceBalanceDue != null && invoiceBalanceDue <= 0) return PaymentNeed.paid;
  if (accountBalance != null && accountBalance <= 0) return PaymentNeed.coveredByBalance;
  return PaymentNeed.pay;
}
