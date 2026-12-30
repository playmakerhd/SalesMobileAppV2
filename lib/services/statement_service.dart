import 'dart:convert';
import '../core/api_client.dart';

class StatementReport {
  final List<int> bytes;
  final String mimeType;
  StatementReport({required this.bytes, required this.mimeType});
}

class StatementService {
  StatementService(this._client);
  final ApiClient _client;

  Future<StatementReport> getCustomerStatement({
    required String customerId,
    required DateTime periodFrom,
    required DateTime periodTo,
    String reportType = 'pdf',
  }) async {
    final data = await _client.get('api/GetCustomerStatementReport/{token}', query: {
      'reportType': reportType,
      'customerId': customerId,
      'periodFrom': periodFrom.toIso8601String(),
      'periodTo': periodTo.toIso8601String(),
    });
    final map = data as Map<String, dynamic>;
    final base64Str = (map['Base64'] ?? map['base64']).toString();
    final mimeType = (map['MimeType'] ?? map['mimeType'])?.toString() ?? 'application/pdf';
    return StatementReport(bytes: base64Decode(base64Str), mimeType: mimeType);
  }
}
