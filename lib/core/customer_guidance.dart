import '../models/bank_transfer.dart';
import '../models/sales_order.dart';
import '../models/shipping_method.dart';
import '../widgets/common.dart';
import 'order_status.dart';

class Guidance {
  const Guidance(this.title, this.message, [this.tone = HintTone.info]);
  final String title;
  final String message;
  final HintTone tone;
}

class CustomerGuidance {
  CustomerGuidance._();

  static const stages = ['Submitted', 'Confirmed', 'Packed', 'Invoiced'];

  static int stageOf(SalesOrder o) {
    if (o.invoiced == true || o.shipped == true) return 3;
    if (o.picked == true) return 2;
    if (o.posted == true) return 1;
    return 0;
  }

  static bool isPickup(SalesOrder o) => ShippingMethod.fromId(o.shipMethodId) == ShippingMethod.localPickup;

  static String statusLine(SalesOrder o, BankTransfer? payment) {
    final paymentText = switch (payment?.status) {
      BankTransferStatus.pending => 'payment being checked',
      BankTransferStatus.confirmed => 'paid',
      BankTransferStatus.rejected => 'payment not accepted',
      null => null,
    };
    return paymentText == null ? o.customerStatus : '${o.customerStatus} · $paymentText';
  }

  static Guidance forOrder(SalesOrder o, {BankTransfer? payment}) {
    if (stageOf(o) == 0 && payment != null) {
      switch (payment.status) {
        case BankTransferStatus.pending:
          return const Guidance(
            'Checking your payment',
            'We\'re checking your bank transfer against our statement. Once it\'s verified we\'ll confirm your order.',
          );
        case BankTransferStatus.confirmed:
          return Guidance(
            'Payment received',
            'Your payment${payment.receiptId == null ? '' : ' (receipt ${payment.receiptId})'} is confirmed. '
                'We\'ll confirm and prepare your order shortly.',
            HintTone.success,
          );
        case BankTransferStatus.rejected:
          return Guidance(
            'Payment not accepted',
            '${payment.rejectionReason ?? 'We could not verify your transfer.'} Open Payments to send new proof.',
            HintTone.warning,
          );
      }
    }
    switch (stageOf(o)) {
      case 0 when o.onHold:
        return const Guidance(
          'On hold — payment needed',
          "Your account balance doesn't cover this order yet. Pay for it from the Payments tab and we'll "
              'release it as soon as the payment is confirmed.',
          HintTone.warning,
        );
      case 0:
        return const Guidance(
          'Waiting for confirmation',
          'We\'ve received your order and will confirm it shortly. Nothing else is needed from you yet.',
        );
      case 1:
        return o.backordered == true
            ? const Guidance(
                'Confirmed — waiting for stock',
                'Some items are out of stock right now. We\'ll prepare your order as soon as they arrive.',
                HintTone.warning,
              )
            : Guidance(
                'Confirmed',
                isPickup(o)
                    ? 'We\'re preparing your order. We\'ll let you know when it\'s ready to collect.'
                    : 'We\'re preparing your order for delivery.',
              );
      case 2:
        return Guidance(
          isPickup(o) ? 'Ready to collect' : 'Packed for delivery',
          isPickup(o)
              ? 'Your order is packed. Bring your order number (${o.orderNumber ?? ''}) when you collect it.'
              : 'Your order is packed and will be on its way soon.',
          HintTone.success,
        );
      default:
        return const Guidance(
          'Invoiced',
          'Your invoice is ready. Pay any balance from the Payments tab, and find the invoice under Documents.',
          HintTone.success,
        );
    }
  }

  static Guidance dashboard(List<SalesOrder> orders, {Map<String, BankTransfer> payments = const {}}) {
    if (orders.isEmpty) {
      return const Guidance('Welcome', 'Place your first order — browse the catalogue, then choose pickup or delivery.');
    }
    List<String> unbookedWith(BankTransferStatus status) => orders
        .where((o) => stageOf(o) == 0 && payments[o.orderNumber]?.status == status)
        .map((o) => o.orderNumber ?? '')
        .toList();
    final rejected = unbookedWith(BankTransferStatus.rejected);
    if (rejected.isNotEmpty) {
      return Guidance(
        'Payment not accepted',
        'We could not verify the transfer for ${rejected.join(', ')}. Open Payments to see why and send new proof.',
        HintTone.warning,
      );
    }
    final held = orders
        .where((o) => o.onHold && payments[o.orderNumber] == null)
        .map((o) => o.orderNumber ?? '')
        .toList();
    if (held.isNotEmpty) {
      return Guidance(
        'Payment needed',
        '${held.join(', ')} ${held.length == 1 ? 'is' : 'are'} on hold until paid. Open Payments to pay.',
        HintTone.warning,
      );
    }
    final ready = orders.where((o) => stageOf(o) == 2 && isPickup(o)).toList();
    if (ready.isNotEmpty) {
      return Guidance(
        'Ready to collect',
        '${ready.map((o) => o.orderNumber).join(', ')} ${ready.length == 1 ? 'is' : 'are'} packed and ready for pickup.',
        HintTone.success,
      );
    }
    final paid = unbookedWith(BankTransferStatus.confirmed);
    if (paid.isNotEmpty) {
      return Guidance(
        'Payment received',
        'Payment for ${paid.join(', ')} is confirmed. We\'ll confirm and prepare ${paid.length == 1 ? 'it' : 'them'} shortly.',
        HintTone.success,
      );
    }
    final checking = unbookedWith(BankTransferStatus.pending);
    if (checking.isNotEmpty) {
      return Guidance(
        'Checking your payment',
        'We\'re checking your bank transfer for ${checking.join(', ')}. We\'ll confirm the order once it\'s verified.',
      );
    }
    final waiting = orders.where((o) => stageOf(o) == 0).length;
    if (waiting > 0) {
      return Guidance(
        'Waiting for confirmation',
        '$waiting order${waiting == 1 ? '' : 's'} waiting for us to confirm. Tap an order to follow its progress.',
      );
    }
    final awaitingStock = orders.where((o) => stageOf(o) == 1 && o.backordered == true).length;
    if (awaitingStock > 0) {
      return Guidance(
        'Waiting for stock',
        '$awaitingStock confirmed order${awaitingStock == 1 ? ' is' : 's are'} waiting for stock to arrive.',
        HintTone.warning,
      );
    }
    final open = orders.where((o) => o.isOpenForCustomer).length;
    return Guidance(
      open == 0 ? 'All caught up' : 'In progress',
      open == 0
          ? 'All your orders are complete. Place a new order whenever you\'re ready.'
          : 'Tap an order to see where it is.',
      open == 0 ? HintTone.success : HintTone.info,
    );
  }
}
