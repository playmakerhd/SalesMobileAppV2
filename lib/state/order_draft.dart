import 'dart:async';
import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../models/customer.dart';
import '../models/order_detail.dart';
import '../models/sales_order.dart';
import '../models/shipping_method.dart';
import '../services/order_service.dart';

class OrderDraft extends ChangeNotifier {
  OrderDraft(this._orderService);
  final OrderService _orderService;

  final SalesOrder order = SalesOrder(
    currencyId: AppConfig.currencyId,
    currencyExchangeRate: AppConfig.currencyExchangeRate,
  );
  Customer? customer;
  bool calculateTax = false;
  bool isComputing = false;
  String? computeError;
  Timer? _debounce;

  static const cancelAfterDays = 30;

  void setCustomer(Customer c) {
    customer = c;
    order.customerId = c.customerId;
    order.shipToId = null;
    notifyListeners();
    _scheduleRecompute();
  }

  void setDocType(SalesDocType t) {
    order.docType = t;
    notifyListeners();
  }

  void setWarehouse(String? id) {
    order.warehouseId = id;
    notifyListeners();
  }

  void setShipTo(String? id) {
    order.shipToId = id;
    notifyListeners();
  }

  void setApprover(String? id) {
    order.approvedBy = id;
    notifyListeners();
  }

  ShippingMethod? get shippingMethod => ShippingMethod.fromId(order.shipMethodId);

  void setShippingMethod(ShippingMethod method) {
    order.shipMethodId = method.id;
    if (!method.delivers) order.shipToId = null;
    notifyListeners();
  }

  bool get isQuote => order.docType == SalesDocType.quotation;
  String get docLabel => isQuote ? 'quotation' : 'order';

  Iterable<OrderDetailLine> get unpricedLines =>
      order.details.where((d) => (d.itemUnitPrice ?? 0) <= 0);

  String? blockerFor(SaleStep step) {
    switch (step) {
      case SaleStep.customer:
        return customer == null ? 'Choose the customer to continue.' : null;
      case SaleStep.items:
        if (order.details.isEmpty) return 'Add at least one item — tap Add Item or scan a barcode.';
        if (unpricedLines.isNotEmpty) {
          return '${unpricedLines.length} item(s) have no price. Remove them (swipe left) or get them '
              'priced — the ERP won\'t book an unpriced line.';
        }
        return null;
      case SaleStep.delivery:
        if (order.warehouseId == null || order.warehouseId!.isEmpty) {
          return 'Choose the warehouse the goods ship from.';
        }
        if (shippingMethod == null) return 'Choose local pickup or door delivery.';
        if (isQuote && (order.approvedBy == null || order.approvedBy!.isEmpty)) {
          return 'Choose who approves this quotation.';
        }
        return null;
      case SaleStep.review:
        return null;
    }
  }

  SaleStep? get firstIncompleteStep =>
      SaleStep.values.where((s) => blockerFor(s) != null).firstOrNull;

  String? get nextStep {
    final step = firstIncompleteStep;
    return step == null ? null : blockerFor(step);
  }

  bool get isReady => nextStep == null;

  void prepareForSave() {
    final now = DateTime.now();
    order.orderDate ??= now;
    order.orderDueDate ??= now;
    order.orderShipDate ??= now;
    order.orderCancelDate ??= now.add(const Duration(days: cancelAfterDays));
    order.warehouseId ??= customer?.warehouseId;
    for (final line in order.details) {
      line.warehouseId = order.warehouseId;
      line.currencyId = AppConfig.currencyId;
      line.currencyExchangeRate = AppConfig.currencyExchangeRate;
      line.subTotal = line.lineTotal;
      line.total = line.lineTotal;
    }
    order.subtotal ??= localSubTotal;
    order.total ??= localSubTotal - (order.discountAmount ?? 0);
  }

  void addLine(OrderDetailLine line) {
    _insertLine(order.details.length, line);
  }

  void repeatLine(int index) {
    _insertLine(index + 1, order.details[index].repeated());
  }

  void _insertLine(int index, OrderDetailLine line) {
    line.invoicedDate ??= DateUtils.dateOnly(DateTime.now());
    order.details.insert(index, line);
    notifyListeners();
    _scheduleRecompute();
  }

  void setLineInvoiceDate(int index, DateTime date) {
    order.details[index].invoicedDate = DateUtils.dateOnly(date);
    notifyListeners();
  }

  int lineCountFor(String itemId) => order.details.where((d) => d.itemId == itemId).length;

  void removeLastLineOf(String itemId) {
    final index = order.details.lastIndexWhere((d) => d.itemId == itemId);
    if (index >= 0) removeLine(index);
  }

  void updateLineQty(int index, double qty) {
    order.details[index].orderQty = qty;
    notifyListeners();
    _scheduleRecompute();
  }

  void removeLine(int index) {
    order.details.removeAt(index);
    notifyListeners();
    _scheduleRecompute();
  }

  void setDiscountPercent(double? pct) {
    order.discountPers = pct;
    notifyListeners();
    _scheduleRecompute();
  }

  void setCalculateTax(bool value) {
    calculateTax = value;
    notifyListeners();
    _scheduleRecompute();
  }

  double get totalQty => order.computedTotalQty;
  double get localSubTotal => order.computedSubTotal;

  void _scheduleRecompute() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), _recompute);
  }

  Future<void> _recompute() async {
    if (order.details.isEmpty) return;
    isComputing = true;
    computeError = null;
    notifyListeners();
    try {
      final payload = {
        'CustomerId': order.customerId,
        'Subtotal': localSubTotal,
        'DiscountPers': order.discountPers,
        'orderDetail': order.details.map((d) => d.toJson()).toList(),
      };
      final result = await _orderService.computeSummary(payload);
      order.subtotal = (result['Subtotal'] as num?)?.toDouble() ?? localSubTotal;
      order.discountAmount = (result['DiscountAmount'] as num?)?.toDouble();
      order.taxAmount = (result['TaxAmount'] as num?)?.toDouble();
      order.total = (result['Total'] as num?)?.toDouble() ?? order.subtotal;
    } catch (e) {
      computeError = e.toString();
      order.subtotal = localSubTotal;
      order.total = localSubTotal - (order.discountAmount ?? 0);
    } finally {
      isComputing = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

enum SaleStep { customer, items, delivery, review }
