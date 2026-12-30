import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class PaymentCancelledScreen extends StatelessWidget {
  const PaymentCancelledScreen({super.key, required this.amount, required this.payee});
  final String amount;
  final String payee;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(Gap.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cancel_outlined, size: 64, color: Theme.of(context).colorScheme.error),
              const SizedBox(height: Gap.md),
              Text('Payment Cancelled', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: Gap.sm),
              Text('Use one of the payment methods below to pay $amount to $payee',
                  textAlign: TextAlign.center),
              const SizedBox(height: Gap.lg),
              FilledButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PaymentSuccessScreen extends StatelessWidget {
  const PaymentSuccessScreen({super.key, required this.amount});
  final String amount;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(Gap.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle_outline, size: 64, color: Colors.green),
              const SizedBox(height: Gap.md),
              Text('Payment Successful', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: Gap.sm),
              Text(amount, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: Gap.lg),
              FilledButton(
                onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
