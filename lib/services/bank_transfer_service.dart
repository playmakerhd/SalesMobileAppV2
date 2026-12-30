import 'dart:typed_data';
import '../core/api_client.dart';
import '../models/bank_transfer.dart';

class BankTransferService {
  BankTransferService(this._client);
  final ApiClient _client;

  List<Map<String, dynamic>> _maps(dynamic data) =>
      data is List ? data.whereType<Map<String, dynamic>>().toList() : const [];

  Future<List<CustomerPaymentAccount>> accounts() async {
    final data = await _client.get('api/GetCustomerPaymentAccounts/{token}');
    return _maps(data).map(CustomerPaymentAccount.fromJson).where((a) => a.accountNumber.isNotEmpty).toList();
  }

  Future<List<BankTransfer>> forCustomer(String customerId) async {
    final data = await _client.get('api/CustomerBankTransfers/{token}', query: {'CustomerId': customerId});
    return _maps(data).map(BankTransfer.fromJson).toList();
  }

  Future<Map<String, BankTransfer>> latestByOrder(String customerId) async {
    final latest = <String, BankTransfer>{};
    for (final t in await forCustomer(customerId)) {
      final current = latest[t.orderNumber];
      if (current == null || (t.submittedDate ?? DateTime(0)).isAfter(current.submittedDate ?? DateTime(0))) {
        latest[t.orderNumber] = t;
      }
    }
    return latest;
  }

  Future<List<BankTransfer>> byStatus(BankTransferStatus status) async {
    final value = switch (status) {
      BankTransferStatus.pending => 'Pending',
      BankTransferStatus.confirmed => 'Confirmed',
      BankTransferStatus.rejected => 'Rejected',
    };
    final data = await _client.get('api/CustomerBankTransfers/{token}', query: {'Status': value});
    final list = _maps(data).map(BankTransfer.fromJson).toList();
    list.sort((a, b) => (b.submittedDate ?? DateTime(0)).compareTo(a.submittedDate ?? DateTime(0)));
    return list;
  }

  Future<List<BankTransfer>> pending() => byStatus(BankTransferStatus.pending);

  Future<BankTransfer?> submit({
    required String customerId,
    required String orderNumber,
    required String bankId,
    required double amount,
    String? reference,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final data = await _client.uploadFile(
      'api/CustomerBankTransfer/{token}',
      fieldName: 'Proof',
      fileName: fileName,
      bytes: bytes,
      fields: {
        'CustomerId': customerId,
        'OrderNumber': orderNumber,
        'BankId': bankId,
        'Amount': amount.toStringAsFixed(2),
        if (reference != null && reference.isNotEmpty) 'Reference': reference,
      },
    );
    return data is Map<String, dynamic> ? BankTransfer.fromJson(data) : null;
  }

  Future<String?> confirm(BankTransfer transfer) async {
    final result = await _client.postResult('api/CustomerBankTransfer/confirm/{token}', body: {
      'TransferId': transfer.transferId,
      if (transfer.rowVersion != null) 'RowVersion': transfer.rowVersion,
    });
    return result.message;
  }

  Future<void> reject(BankTransfer transfer, String reason) async {
    await _client.post('api/CustomerBankTransfer/reject/{token}', body: {
      'TransferId': transfer.transferId,
      'Reason': reason,
      if (transfer.rowVersion != null) 'RowVersion': transfer.rowVersion,
    });
  }

  Future<({List<int> bytes, String contentType})> proof(BankTransfer transfer) =>
      _client.getBytes('api/CustomerBankTransfer/proof/{token}', query: {'transferId': transfer.transferId});
}
