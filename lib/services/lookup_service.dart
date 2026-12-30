import '../core/api_client.dart';
import '../core/json_keys.dart';

class LookupOption {
  const LookupOption(this.id, this.label, {this.detail});
  final String id;
  final String label;
  final String? detail;

  String get name => (label.isEmpty || label == id) ? id : '$label ($id)';

  String get display => detail == null ? name : '$name · $detail';
}

class LookupService {
  LookupService(this._client);
  final ApiClient _client;

  List<LookupOption>? _warehouses;
  List<LookupOption>? _quoteApprovers;
  List<LookupOption>? _receiptTypes;
  List<LookupOption>? _banks;
  List<LookupOption>? _branches;

  List<Map<String, dynamic>> _rows(dynamic data) =>
      data is List ? data.whereType<Map<String, dynamic>>().toList() : const [];

  List<LookupOption> _options(dynamic data, String idKey, String labelKey) {
    final seen = <String>{};
    final out = <LookupOption>[];
    for (final row in _rows(data)) {
      final id = jsonValue(row, idKey)?.toString().trim() ?? '';
      if (id.isEmpty || !seen.add(id)) continue;
      out.add(LookupOption(id, jsonValue(row, labelKey)?.toString().trim() ?? id));
    }
    return out;
  }

  static List<LookupOption> parseWarehouses(dynamic data) {
    final seen = <String>{};
    final out = <LookupOption>[];
    for (final row in data is List ? data.whereType<Map<String, dynamic>>() : const <Map<String, dynamic>>[]) {
      final id = jsonValue(row, 'WarehouseId')?.toString().trim() ?? '';
      if (id.isEmpty || !seen.add(id)) continue;
      final name = jsonValue(row, 'WarehouseName')?.toString().trim();
      final address = [
        jsonValue(row, 'WarehouseAddress1'),
        jsonValue(row, 'WarehouseCity'),
        jsonValue(row, 'WarehouseState'),
      ].map((v) => v?.toString().trim() ?? '').where((v) => v.isNotEmpty).join(', ');
      out.add(LookupOption(id, (name == null || name.isEmpty) ? id : name, detail: address.isEmpty ? null : address));
    }
    return out;
  }

  Future<List<LookupOption>> warehouses() async =>
      _warehouses ??= parseWarehouses(await _client.get('api/GetWarehouse/{token}'));

  Future<List<LookupOption>> shipTos(String customerId) async {
    final data = await _client
        .get('api/GetCustomerShipToLocations/{token}', query: {'CustomerId': customerId});
    final out = <LookupOption>[];
    for (final row in _rows(data)) {
      final id = jsonValue(row, 'ShipToId')?.toString().trim() ?? '';
      if (id.isEmpty) continue;
      final name = jsonValue(row, 'ShipToName')?.toString().trim() ?? id;
      final address = [jsonValue(row, 'ShipToAddress1'), jsonValue(row, 'ShipToCity'), jsonValue(row, 'ShipToState')]
          .map((v) => v?.toString().trim() ?? '')
          .where((v) => v.isNotEmpty)
          .join(', ');
      out.add(LookupOption(id, name, detail: address.isEmpty ? null : address));
    }
    return out;
  }

  Future<List<LookupOption>> quoteApprovers() async =>
      _quoteApprovers ??= _options(
              await _client.get('api/GetQuoteApprovers/{token}'), 'ApproverId', 'ApproverName')
          .where((o) => o.id.isNotEmpty)
          .toList();

  Future<List<LookupOption>> receiptTypes() async =>
      _receiptTypes ??= _options(await _client.get('api/GetReceiptTypes/{token}'),
          'ReceiptTypeId', 'ReceiptTypeDescription');

  Future<List<LookupOption>> banks() async =>
      _banks ??= _options(await _client.get('api/GetAllBanks/{token}'), 'BankId', 'BankName');

  Future<List<LookupOption>> branches() async {
    if (_branches != null) return _branches!;
    final data = await _client.get('api/branch/{token}');
    _branches = data is List
        ? data.map((b) => b.toString()).where((b) => b.isNotEmpty).map((b) => LookupOption(b, b)).toList()
        : const [];
    return _branches!;
  }
}
