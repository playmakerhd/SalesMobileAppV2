import '../core/api_client.dart';
import '../models/item.dart';

class ItemService {
  ItemService(this._client);
  final ApiClient _client;

  Future<List<InventoryItem>> searchByName(String name) async {
    final data = await _client.get('api/GetInventoryItemByName/{token}', query: {'ItemName': name});
    return _parseList(data);
  }

  Future<List<InventoryItem>> listAll({String? mode}) async {
    final data = await _client.get(
      'api/GetInventoryItems/{token}',
      query: (mode == null || mode.isEmpty) ? null : {'Mode': mode},
    );
    return _parseList(data);
  }

  Future<InventoryItem?> byId(String itemId) async {
    final data = await _client.get('api/GetInventoryItemById/{token}', query: {'ItemID': itemId});
    if (data == null) return null;
    return InventoryItem.fromJson(data as Map<String, dynamic>);
  }

  Future<InventoryItem?> byUpc(String upc) async {
    final data = await _client.get('api/GetInventoryByUPC/{token}/$upc');
    if (data == null) return null;
    return InventoryItem.fromJson(data as Map<String, dynamic>);
  }

  List<InventoryItem> _parseList(dynamic data) {
    if (data is List) {
      return data.map((e) => InventoryItem.fromJson(e as Map<String, dynamic>)).toList();
    }
    return [];
  }
}
