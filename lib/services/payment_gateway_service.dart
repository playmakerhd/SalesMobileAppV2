import '../core/api_client.dart';
import '../core/json_keys.dart';
import '../models/sales_order.dart';

class PaystackCheckout {
  final String authorizationUrl;
  final String reference;
  PaystackCheckout({required this.authorizationUrl, required this.reference});
}

class PaymentStart {
  const PaymentStart({this.checkout, this.amountToPay, this.availableCredit});
  final PaystackCheckout? checkout;
  final double? amountToPay;
  final double? availableCredit;

  bool get coveredByCredit => checkout == null && amountToPay != null && amountToPay! <= 0;
}

class PaymentGatewayService {
  PaymentGatewayService(this._client);
  final ApiClient _client;

  Future<Map<String, dynamic>> initialize(Map<String, dynamic> orderPayload) async {
    final data = await _client.post('api/PaymentInitialization/{token}', body: orderPayload);
    return (data as Map<String, dynamic>?) ?? {};
  }

  Future<PaymentStart> initializeForOrder(SalesOrder order) async {
    final payload = {
      'CustomerId': order.customerId,
      'orderDetail': order.details.map((d) => d.toJson()).toList(),
    };

    double? amountToPay;
    double? availableCredit;
    try {
      final summary = await _client.post('api/ComputeOrderSummary/{token}', body: payload);
      if (summary is Map<String, dynamic>) {
        amountToPay = (jsonValue(summary, 'AmountToPay') as num?)?.toDouble();
        availableCredit = (jsonValue(summary, 'AvailableCredit') as num?)?.toDouble();
      }
    } catch (_) {}

    if (amountToPay != null && amountToPay <= 0) {
      return PaymentStart(amountToPay: amountToPay, availableCredit: availableCredit);
    }

    final data = await initialize(payload);
    final url = (data['authorization_url'] ?? data['AuthorizationUrl'])?.toString();
    final reference = (data['reference'] ?? data['Reference'])?.toString();
    return PaymentStart(
      checkout: url == null || url.isEmpty ? null : PaystackCheckout(authorizationUrl: url, reference: reference ?? ''),
      amountToPay: amountToPay,
      availableCredit: availableCredit,
    );
  }
}
