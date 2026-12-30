import '../config/app_config.dart';
import '../core/api_client.dart';
import '../core/json_keys.dart';

class ReceiptService {
  ReceiptService(this._client);
  final ApiClient _client;

  Future<List<dynamic>> postedByCustomerId(String customerId) async {
    final data = await _client
        .get('api/GetPostedReceiptsByCustomerId/{token}', query: {'CustomerId': customerId});
    return data is List ? data : [];
  }

  Future<String?> applyPayment({
    required String customerId,
    required String invoiceNumber,
    required String receiptTypeId,
    required String bankId,
    required String branchCode,
    required String reference,
    required double amount,
  }) async {
    final now = DateTime.now().toIso8601String();
    final created = await _client.postResult('api/receipt/{token}', body: {
      'IdempotencyKey': 'rcpt-${DateTime.now().microsecondsSinceEpoch}',
      'ReceiptTransType': 'customer',
      'ReceiptTypeId': receiptTypeId,
      'CustomerId': customerId,
      'BankId': bankId,
      'Reference': reference,
      'Amount': amount,
      'CurrencyId': AppConfig.currencyId,
      'CurrencyExchangeRate': AppConfig.currencyExchangeRate,
      'TransactionDate': now,
      'ReceiptDetails': [
        {
          'CustomerId': customerId,
          'DocumentNumber': invoiceNumber,
          'AppliedAmount': amount,
          'BankId': bankId,
          'BranchCode': branchCode,
          'CurrencyId': AppConfig.currencyId,
          'CurrencyExchangeRate': AppConfig.currencyExchangeRate,
        }
      ],
    });

    String? receiptId;
    final data = created.data;
    final row = data is List && data.isNotEmpty ? data.first : data;
    if (row is Map<String, dynamic>) receiptId = jsonValue(row, 'ReceiptId')?.toString();
    if (receiptId == null || receiptId.isEmpty) return null;

    await _client.post('api/PostReceipt/{token}',
        query: {'receiptId': receiptId, 'transactionType': 'customer'});
    return receiptId;
  }
}
