import '../core/api_client.dart';
import '../models/customer.dart';

class CustomerService {
  CustomerService(this._client);
  final ApiClient _client;

  Future<List<Customer>> search(String term) async {
    final data = await _client.get('api/GetCustomers/{token}', query: {
      'Pagination.Page': 1,
      'Pagination.ItemsPerPage': 1000,
    });
    final words = term.trim().toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final matches = _parseList(data).where((c) {
      if (words.isEmpty) return true;
      final haystack = [c.customerId, c.customerName, c.customerFirstName, c.customerLastName, c.customerEmail, c.customerPhone]
          .whereType<String>()
          .join(' ')
          .toLowerCase();
      return words.every(haystack.contains);
    }).toList()
      ..sort((a, b) => _sortName(a).compareTo(_sortName(b)));
    return matches;
  }

  static String _sortName(Customer c) => (c.customerName ?? c.customerId ?? '').trim().toLowerCase();

  Future<Customer?> getById(String customerId) async {
    final data = await _client.get('api/GetCustomerById/{token}', query: {'Id': customerId});
    if (data == null) return null;
    return Customer.fromJson(data as Map<String, dynamic>);
  }

  Future<void> create(Map<String, dynamic> dto) async {
    await _client.post('api/CreateCustomer/{token}', body: dto);
  }

  Future<List<String>> customerClasses() async {
    final data = await _client.get('api/GetTransactionTypesByModule/{token}', query: {
      'module': 'Customer',
      'Page': 1,
      'ItemsPerPage': 100,
    });
    final list = data is List ? data : (data is Map<String, dynamic> ? (data['Data'] ?? data['data']) : null);
    if (list is! List) return [];
    return list
        .whereType<Map<String, dynamic>>()
        .map((e) => (e['TransactionTypeId'] ?? e['transactionTypeId'])?.toString())
        .whereType<String>()
        .where((s) => s.trim().isNotEmpty)
        .toList();
  }

  List<Customer> _parseList(dynamic data) {
    if (data is List) {
      return data.map((e) => Customer.fromJson(e as Map<String, dynamic>)).toList();
    }
    if (data is Map<String, dynamic>) {
      final page = data['Data'] ?? data['data'];
      if (page is List) {
        return page.map((e) => Customer.fromJson(e as Map<String, dynamic>)).toList();
      }
    }
    return [];
  }
}
