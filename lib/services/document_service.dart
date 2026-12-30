import 'dart:typed_data';
import '../core/api_client.dart';

class DocumentService {
  DocumentService(this._client);
  final ApiClient _client;

  Future<void> upload({
    required String fileName,
    required Uint8List bytes,
    required String transactionNumber,
    required String transactionType,
  }) async {
    await _client.uploadFile(
      'api/UploadDocument/{token}',
      fieldName: 'file',
      fileName: fileName,
      bytes: bytes,
      fields: {
        'transactionNumber': transactionNumber,
        'transactionType': transactionType,
      },
    );
  }
}
