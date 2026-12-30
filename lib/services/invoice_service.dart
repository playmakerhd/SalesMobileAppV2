import '../core/api_client.dart';

class InvoiceService {
  InvoiceService(this._client);
  final ApiClient _client;

  Future<List<dynamic>> getAll() async {
    final data = await _client.get('api/GetAllInvoices/{token}');
    return data is List ? data : (data is Map && data['Data'] is List ? data['Data'] as List : []);
  }

  Future<Map<String, dynamic>?> byInvoiceNumber(String invoiceNumber) async {
    final data =
        await _client.get('api/GetInvoiceById/{token}', query: {'invoiceNumber': invoiceNumber});
    return data as Map<String, dynamic>?;
  }

  Future<List<dynamic>> postedByCustomerId(String customerId) async {
    final data = await _client
        .get('api/GetPostedInvoicesByCustomerId/{token}', query: {'CustomerId': customerId});
    return data is List ? data : [];
  }

  Future<void> post(String transactionNumber) async {
    await _client.post('api/invoice/post/{token}', body: {'TransactionNumber': transactionNumber});
  }

  Future<void> voidInvoice(String invoiceNumber) async {
    throw UnimplementedError(
      'Void is not yet available on the backend for Invoices. '
      'See API gap analysis — needs api/invoice/void/{token} on SalesController.',
    );
  }
}
