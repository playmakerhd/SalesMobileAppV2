import '../core/api_client.dart';
import '../core/api_exception.dart';
import '../core/backend_messages.dart';
import '../core/json_keys.dart';

class QuoteState {
  const QuoteState({
    required this.booked,
    required this.approved,
    required this.converted,
    this.approvedBy,
    this.total,
  });
  final bool booked;
  final bool approved;
  final bool converted;
  final String? approvedBy;
  final double? total;
}

class OrderState {
  const OrderState({
    required this.booked,
    required this.onHold,
    required this.backordered,
    required this.picked,
    required this.invoiced,
    this.invoiceNumber,
    this.total,
    this.balanceDue,
  });
  final bool booked;
  final bool onHold;
  final bool backordered;
  final bool picked;
  final bool invoiced;
  final String? invoiceNumber;
  final double? total;
  final double? balanceDue;
}

class StepResult {
  const StepResult(this.message, {this.warning, this.onHold = false});
  final String message;
  final String? warning;
  final bool onHold;
}

class SalesWorkflowService {
  SalesWorkflowService(this._client);
  final ApiClient _client;

  bool _flag(Map<String, dynamic> json, String key) => jsonValue(json, key) == true;
  double? _num(Map<String, dynamic> json, String key) => (jsonValue(json, key) as num?)?.toDouble();

  Map<String, dynamic>? _first(dynamic data) {
    if (data is List && data.isNotEmpty && data.first is Map<String, dynamic>) {
      return data.first as Map<String, dynamic>;
    }
    return data is Map<String, dynamic> ? data : null;
  }

  Future<QuoteState> quoteState(String number) async {
    final row = _first(await _client.get('api/GetQuotesById/{token}', query: {'OrderNumber': number}));
    if (row == null) throw ApiException('Quotation $number was not found.');
    return QuoteState(
      booked: _flag(row, 'Posted'),
      approved: _flag(row, 'Approved'),
      converted: _flag(row, 'Converted'),
      approvedBy: jsonValue(row, 'ApprovedBy')?.toString(),
      total: _num(row, 'Total'),
    );
  }

  Future<OrderState> orderState(String number) async {
    final row = _first(await _client.get('api/GetOrderById/{token}', query: {'OrderNumber': number}));
    if (row == null) throw ApiException('Order $number was not found.');
    final invoiceNumber = jsonValue(row, 'InvoiceNumber')?.toString();
    return OrderState(
      booked: _flag(row, 'Posted'),
      onHold: !_flag(row, 'Posted') && (jsonValue(row, 'OrderTypeId')?.toString().trim().toLowerCase() == 'hold'),
      backordered: _flag(row, 'Backordered'),
      picked: _flag(row, 'Picked'),
      invoiced: _flag(row, 'Invoiced'),
      invoiceNumber: (invoiceNumber == null || invoiceNumber.isEmpty) ? null : invoiceNumber,
      total: _num(row, 'Total'),
      balanceDue: _num(row, 'BalanceDue'),
    );
  }

  StepResult _result(ApiResult r, String fallback) {
    final msg = (r.message ?? '').trim();
    final match = RegExp(r'with\s+warning\s*[:;]\s*(.+)$', caseSensitive: false).firstMatch(msg);
    if (match != null) return StepResult(fallback, warning: match.group(1)!.trim());
    return StepResult(msg.isEmpty ? fallback : msg);
  }

  StepResult _batchResult(ApiResult r, String number, String fallback) {
    final rows = r.data is List ? (r.data as List).whereType<Map<String, dynamic>>() : const <Map<String, dynamic>>[];
    for (final row in rows) {
      final id = jsonValue(row, 'TransactionID')?.toString();
      if (id != null && id != number) continue;
      final status = jsonValue(row, 'Status')?.toString().toLowerCase();
      final detail = jsonValue(row, 'ErrorMessage')?.toString().trim();
      final hasDetail = detail != null && detail.isNotEmpty && detail != 'null' && detail != 'Success';
      if (status == 'failed') throw ApiException(hasDetail ? detail : (r.message ?? fallback));
      return StepResult(fallback, warning: hasDetail ? detail : null);
    }
    return _result(r, fallback);
  }

  Future<StepResult> bookQuote(String number) async => _result(
      await _client.postResult('api/BookQuote/{token}', query: {'TransactionNumber': number}),
      'Quotation booked');

  Future<StepResult> approveQuote(String number) async => _result(
      await _client.postResult('api/ApproveQuote/{token}', query: {'TransactionNumber': number}),
      'Quotation approved');

  Future<StepResult> convertQuoteToOrder(String number) async => _batchResult(
      await _client.postResult('api/BatchConvertQuoteToOrder/{token}', body: {
        'TransactionId': [number]
      }),
      number,
      'Converted to order $number');

  Future<StepResult> bookOrder(String number) async {
    final result = _result(
        await _client.postResult('api/BookOrder/{token}', body: {'TransactionNumber': number}), 'Order booked');
    final heldMessage = result.warning?.toLowerCase().contains('on hold') == true;
    return heldMessage ? StepResult('Order put on hold', warning: result.warning, onHold: true) : result;
  }

  Future<StepResult> bookThroughInvoice(String number, {bool release = false}) async {
    final booked = release ? await releaseOrder(number) : await bookOrder(number);
    if (booked.onHold) return booked;
    try {
      await pickOrder(number);
      final invoiced = await invoiceOrder(number);
      return StepResult(
        release ? 'Order released, booked and invoiced' : 'Order booked and invoiced',
        warning: booked.warning ?? invoiced.warning,
      );
    } on ApiException catch (e) {
      final reason = explainBackendMessage(e.message) ?? e.message;
      throw ApiException('The order is booked, but it could not be invoiced automatically. $reason');
    }
  }

  Future<StepResult> releaseOrder(String number) async {
    final r = await _client.postResult('api/ReleaseOrderOnHold/{token}', body: {'TransactionNumber': number});
    final msg = (r.message ?? '').trim();
    final colon = msg.indexOf(':');
    final detail = colon >= 0 ? msg.substring(colon + 1).trim() : '';
    return StepResult('Order released and booked', warning: detail.isEmpty ? null : detail);
  }

  Future<StepResult> pickOrder(String number) async => _result(
      await _client.postResult('api/PickOrder/{token}', query: {'transactionNumber': number}),
      'Order picked and packed');

  Future<StepResult> invoiceOrder(String number) async => _batchResult(
      await _client.postResult('api/BatchConvertOrderToInvoice/{token}', body: {
        'OrderNumber': [number]
      }),
      number,
      'Invoice created and posted');
}
