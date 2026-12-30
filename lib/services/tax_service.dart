import '../core/api_client.dart';

class TaxService {
  TaxService(this._client);
  final ApiClient _client;

  Future<List<dynamic>> getTaxGroups() async {
    final data = await _client.get('api/GetTaxGroupsInventory/{token}');
    return data is List ? data : [];
  }
}
