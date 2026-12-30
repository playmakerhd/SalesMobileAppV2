import '../core/api_exception.dart';
import '../core/json_keys.dart';
import '../core/api_client.dart';
import '../models/sales_order.dart';

class OrderService {
  OrderService(this._client);
  final ApiClient _client;

  String _route(SalesDocType t) => t == SalesDocType.order ? 'api/order/{token}' : 'api/quote/{token}';

  Future<String> create(SalesOrder order) async {
    final result = await _client.postResult(_route(order.docType), body: order.toCreateJson());
    final data = result.data;
    final row = data is List && data.isNotEmpty ? data.first : data;
    final fromData = row is Map<String, dynamic> ? jsonValue(row, 'OrderNumber')?.toString() : null;
    final number = (fromData != null && fromData.isNotEmpty) ? fromData : result.message;
    if (number == null || number.isEmpty) {
      throw ApiException('The document was saved but no number came back — check the back office.');
    }
    return number;
  }

  Future<dynamic> update(SalesOrder order) =>
      _client.put(_route(order.docType), body: order.toUpdateJson());

  Future<List<SalesOrder>> list({int pageSize = 200}) async {
    final data = await _client.get('api/GetAllOrders/{token}', query: {
      'Pagination.Page': '1',
      'Pagination.ItemsPerPage': '$pageSize',
      'SortProperty': 'OrderDate',
      'SortDirection': 'Descending',
    });
    if (data is! List) return [];
    return data.whereType<Map<String, dynamic>>().map(SalesOrder.fromJson).toList();
  }

  Future<List<SalesOrder>> byCustomerId(String customerId) async {
    final data = await _client.get('api/GetOrderByCustomerId/{token}', query: {'CustomerId': customerId});
    if (data is! List) return [];
    return data.map((e) => SalesOrder.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<SalesOrder?> byOrderNumber(String orderNumber) async {
    final data = await _client.get('api/GetOrderById/{token}', query: {'OrderNumber': orderNumber});
    if (data is List) {
      return data.isEmpty ? null : SalesOrder.fromJson(data.first as Map<String, dynamic>);
    }
    if (data is Map<String, dynamic>) return SalesOrder.fromJson(data);
    return null;
  }

  Future<Map<String, dynamic>> computeSummary(Map<String, dynamic> orderPayload) async {
    final data = await _client.post('api/ComputeOrderSummary/{token}', body: orderPayload);
    return (data as Map<String, dynamic>?) ?? {};
  }

  Future<void> cloneOrder(String orderNumber) async {
    await _client.post('api/CloneOrder/{token}', query: {'orderNumber': orderNumber});
  }

  Future<void> voidOrder(String orderNumber) async {
    throw UnimplementedError(
      'Void is not yet available on the backend for Sales Orders/Quotes/Invoices. '
      'See API gap analysis — needs api/order/void/{token} on SalesController.',
    );
  }
}
