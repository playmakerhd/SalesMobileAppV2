import 'dart:convert';
import '../core/api_client.dart';
import '../core/json_keys.dart';

class ReportDocument {
  const ReportDocument({required this.bytes, required this.mimeType});
  final List<int> bytes;
  final String mimeType;
}

enum ReportKind {
  orders,
  closedOrders,
  invoices,
  receipts,
  customerBalances,
  customerStatement,
  customerListing,
  inventoryListing,
}

class ReportService {
  ReportService(this._client);
  final ApiClient _client;

  static String _date(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<ReportDocument> generate(
    ReportKind kind, {
    DateTime? from,
    DateTime? to,
    String? customerId,
  }) async {
    final period = {
      if (from != null) 'periodFrom': _date(from),
      if (to != null) 'periodTo': _date(to),
    };
    final (path, query) = switch (kind) {
      ReportKind.orders => ('api/OrderListReport/{token}', period),
      ReportKind.closedOrders => ('api/ClosedOrderListReport/{token}', period),
      ReportKind.invoices => ('api/InvoiceListingReport/{token}', period),
      ReportKind.receipts => (
          'api/GetReceiptsList/{token}',
          {...period, 'posted': 'true', 'transType': 'Customer'},
        ),
      ReportKind.customerBalances => ('api/CustomerBalanceReport/{token}', period),
      ReportKind.customerStatement => (
          'api/GetCustomerStatementReport/{token}',
          {...period, 'customerId': customerId ?? ''},
        ),
      ReportKind.customerListing => ('api/CustomerListingReport/{token}', <String, String>{}),
      ReportKind.inventoryListing => ('api/GetInventoryItemsListingReport/{token}', <String, String>{}),
    };
    final data = await _client.get(path, query: {'reportType': 'pdf', ...query});
    final map = data is Map<String, dynamic> ? data : const <String, dynamic>{};
    final encoded = jsonValue(map, 'Base64')?.toString() ?? '';
    if (encoded.isEmpty) throw StateError('The report came back empty.');
    return ReportDocument(
      bytes: base64Decode(encoded),
      mimeType: jsonValue(map, 'MimeType')?.toString() ?? 'application/pdf',
    );
  }
}
