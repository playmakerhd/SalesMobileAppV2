import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/payment_form.dart';

class PaymentOnlyScreen extends StatelessWidget {
  const PaymentOnlyScreen({super.key, required this.invoiceNumber, required this.customerId});
  final String invoiceNumber;
  final String customerId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Payment · Invoice $invoiceNumber')),
      body: ListView(
        padding: const EdgeInsets.all(Gap.md),
        children: [
          PaymentForm(
            customerId: customerId,
            invoiceNumber: invoiceNumber,
            onPaid: (_) {
              showApiSuccess(context, 'Payment recorded against invoice $invoiceNumber');
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}
