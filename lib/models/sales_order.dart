import '../core/json_keys.dart';
import 'order_detail.dart';

enum SalesDocType { quotation, order }

class SalesOrder {
  String? transType;
  DateTime? orderDate;
  DateTime? orderDueDate;
  DateTime? orderShipDate;
  DateTime? orderCancelDate;
  bool? memorize;
  String? purchaseOrderNumber;
  String? taxExemptId;
  String? taxGroupId;
  String? customerId;
  String? termsId;
  String? currencyId;
  double? currencyExchangeRate;
  double? subtotal;
  double? discountPers;
  double? discountAmount;
  double? taxPercent;
  double? taxAmount;
  double? taxableSubTotal;
  double? freight;
  bool? taxFreight;
  double? handling;
  double? advertising;
  double? total;
  String? salesman;
  double? commission;
  double? commissionableSales;
  double? comissionalbleCost;
  bool? customerDropShipment;
  String? shipMethodId;
  String? warehouseId;
  String? shipForId;
  String? shipToId;
  String? shippingName;
  String? shippingAddress1;
  String? shippingAddress2;
  String? shippingAddress3;
  String? shippingCity;
  String? shippingState;
  String? shippingZip;
  String? shippingCountry;
  DateTime? serviceStartDate;
  DateTime? serviceEndDate;
  String? performedBy;
  String? glsalesAccount;
  String? glcogaccount;
  String? paymentMethodId;
  double? amountPaid;
  double? balanceDue;
  double? undistributedAmount;
  String? checkNumber;
  DateTime? checkDate;
  String? creditCardTypeId;
  String? creditCardName;
  String? creditCardNumber;
  DateTime? creditCardExpDate;
  String? creditCardCsvnumber;
  String? creditCardBillToZip;
  String? creditCardValidationCode;
  String? creditCardApprovalNumber;
  String? trackingNumber;
  DateTime? invoiceDate;
  String? masterBillOfLading;
  DateTime? masterBillOfLadingDate;
  String? trailerNumber;
  String? trailerPrefix;
  String? headerMemo1;
  String? headerMemo2;
  String? headerMemo3;
  String? headerMemo4;
  String? headerMemo5;
  String? headerMemo6;
  String? headerMemo7;
  String? headerMemo8;
  String? headerMemo9;
  bool? approved;
  String? approvedBy;
  String? depositForGoodsAcc;
  String? bankId;
  String? deliveryNumber;
  String? branchCode;

  String? orderNumber;
  String? companyId;
  String? divisionId;
  String? departmentId;
  String? transactionTypeId;
  String? orderTypeId;
  DateTime? systemDate;
  bool? backordered;
  bool? picked;
  DateTime? pickedDate;
  bool? printed;
  DateTime? printedDate;
  bool? shipped;
  DateTime? shipDate;
  bool? billed;
  DateTime? billedDate;
  bool? invoiced;
  String? invoiceNumber;
  bool? posted;
  DateTime? postedDate;
  double? allowanceDiscountPerc;
  double? cashTendered;
  DateTime? approvedDate;
  String? enteredBy;
  String? lockedBy;
  DateTime? lockTs;
  String? originalOrderNumber;
  DateTime? originalOrderDate;
  String? headerMemo10;
  String? headerMemo11;
  String? headerMemo12;
  String? status;
  bool? converted;
  DateTime? conversionDate;
  String? convertedBy;
  List<dynamic>? workFlowTrail;

  SalesDocType docType;
  String idempotencyKey;
  List<OrderDetailLine> details;

  SalesOrder({
    this.transType,
    this.orderDate,
    this.orderDueDate,
    this.orderShipDate,
    this.orderCancelDate,
    this.memorize,
    this.purchaseOrderNumber,
    this.taxExemptId,
    this.taxGroupId,
    this.customerId,
    this.termsId,
    this.currencyId,
    this.currencyExchangeRate,
    this.subtotal,
    this.discountPers,
    this.discountAmount,
    this.taxPercent,
    this.taxAmount,
    this.taxableSubTotal,
    this.freight,
    this.taxFreight,
    this.handling,
    this.advertising,
    this.total,
    this.salesman,
    this.commission,
    this.commissionableSales,
    this.comissionalbleCost,
    this.customerDropShipment,
    this.shipMethodId,
    this.warehouseId,
    this.shipForId,
    this.shipToId,
    this.shippingName,
    this.shippingAddress1,
    this.shippingAddress2,
    this.shippingAddress3,
    this.shippingCity,
    this.shippingState,
    this.shippingZip,
    this.shippingCountry,
    this.serviceStartDate,
    this.serviceEndDate,
    this.performedBy,
    this.glsalesAccount,
    this.glcogaccount,
    this.paymentMethodId,
    this.amountPaid,
    this.balanceDue,
    this.undistributedAmount,
    this.checkNumber,
    this.checkDate,
    this.creditCardTypeId,
    this.creditCardName,
    this.creditCardNumber,
    this.creditCardExpDate,
    this.creditCardCsvnumber,
    this.creditCardBillToZip,
    this.creditCardValidationCode,
    this.creditCardApprovalNumber,
    this.trackingNumber,
    this.invoiceDate,
    this.masterBillOfLading,
    this.masterBillOfLadingDate,
    this.trailerNumber,
    this.trailerPrefix,
    this.headerMemo1,
    this.headerMemo2,
    this.headerMemo3,
    this.headerMemo4,
    this.headerMemo5,
    this.headerMemo6,
    this.headerMemo7,
    this.headerMemo8,
    this.headerMemo9,
    this.approved,
    this.approvedBy,
    this.depositForGoodsAcc,
    this.bankId,
    this.deliveryNumber,
    this.branchCode,
    this.orderNumber,
    this.companyId,
    this.divisionId,
    this.departmentId,
    this.transactionTypeId,
    this.orderTypeId,
    this.systemDate,
    this.backordered,
    this.picked,
    this.pickedDate,
    this.printed,
    this.printedDate,
    this.shipped,
    this.shipDate,
    this.billed,
    this.billedDate,
    this.invoiced,
    this.invoiceNumber,
    this.posted,
    this.postedDate,
    this.allowanceDiscountPerc,
    this.cashTendered,
    this.approvedDate,
    this.enteredBy,
    this.lockedBy,
    this.lockTs,
    this.originalOrderNumber,
    this.originalOrderDate,
    this.headerMemo10,
    this.headerMemo11,
    this.headerMemo12,
    this.status,
    this.converted,
    this.conversionDate,
    this.convertedBy,
    this.workFlowTrail,
    this.docType = SalesDocType.order,
    String? idempotencyKey,
    List<OrderDetailLine>? details,
  })  : idempotencyKey = idempotencyKey ?? _newKey(),
        details = details ?? [];

  static String _newKey() => DateTime.now().microsecondsSinceEpoch.toString();

  double get computedTotalQty =>
      details.fold(0.0, (sum, d) => sum + d.orderQty);

  double get computedSubTotal =>
      details.fold(0.0, (sum, d) => sum + d.lineTotal);

  Map<String, dynamic> toCreateJson() => {
        'TransType': transType,
        'OrderDate': orderDate?.toIso8601String(),
        'OrderDueDate': orderDueDate?.toIso8601String(),
        'OrderShipDate': orderShipDate?.toIso8601String(),
        'OrderCancelDate': orderCancelDate?.toIso8601String(),
        'Memorize': memorize,
        'PurchaseOrderNumber': purchaseOrderNumber,
        'TaxExemptId': taxExemptId,
        'TaxGroupId': taxGroupId,
        'CustomerId': customerId,
        'TermsId': termsId,
        'CurrencyId': currencyId,
        'CurrencyExchangeRate': currencyExchangeRate,
        'Subtotal': subtotal,
        'DiscountPers': discountPers,
        'DiscountAmount': discountAmount,
        'TaxPercent': taxPercent,
        'TaxAmount': taxAmount,
        'TaxableSubTotal': taxableSubTotal,
        'Freight': freight,
        'TaxFreight': taxFreight,
        'Handling': handling,
        'Advertising': advertising,
        'Total': total,
        'Salesman': salesman,
        'Commission': commission,
        'CommissionableSales': commissionableSales,
        'ComissionalbleCost': comissionalbleCost,
        'CustomerDropShipment': customerDropShipment,
        'ShipMethodId': shipMethodId,
        'WarehouseId': warehouseId,
        'ShipForId': shipForId,
        'ShipToId': shipToId,
        'ShippingName': shippingName,
        'ShippingAddress1': shippingAddress1,
        'ShippingAddress2': shippingAddress2,
        'ShippingAddress3': shippingAddress3,
        'ShippingCity': shippingCity,
        'ShippingState': shippingState,
        'ShippingZip': shippingZip,
        'ShippingCountry': shippingCountry,
        'ServiceStartDate': serviceStartDate?.toIso8601String(),
        'ServiceEndDate': serviceEndDate?.toIso8601String(),
        'PerformedBy': performedBy,
        'GlsalesAccount': glsalesAccount,
        'Glcogaccount': glcogaccount,
        'PaymentMethodId': paymentMethodId,
        'AmountPaid': amountPaid,
        'BalanceDue': balanceDue,
        'UndistributedAmount': undistributedAmount,
        'CheckNumber': checkNumber,
        'CheckDate': checkDate?.toIso8601String(),
        'CreditCardTypeId': creditCardTypeId,
        'CreditCardName': creditCardName,
        'CreditCardNumber': creditCardNumber,
        'CreditCardExpDate': creditCardExpDate?.toIso8601String(),
        'CreditCardCsvnumber': creditCardCsvnumber,
        'CreditCardBillToZip': creditCardBillToZip,
        'CreditCardValidationCode': creditCardValidationCode,
        'CreditCardApprovalNumber': creditCardApprovalNumber,
        'TrackingNumber': trackingNumber,
        'InvoiceDate': invoiceDate?.toIso8601String(),
        'MasterBillOfLading': masterBillOfLading,
        'MasterBillOfLadingDate': masterBillOfLadingDate?.toIso8601String(),
        'TrailerNumber': trailerNumber,
        'TrailerPrefix': trailerPrefix,
        'HeaderMemo1': headerMemo1,
        'HeaderMemo2': headerMemo2,
        'HeaderMemo3': headerMemo3,
        'HeaderMemo4': headerMemo4,
        'HeaderMemo5': headerMemo5,
        'HeaderMemo6': headerMemo6,
        'HeaderMemo7': headerMemo7,
        'HeaderMemo8': headerMemo8,
        'HeaderMemo9': headerMemo9,
        'Approved': approved,
        'ApprovedBy': approvedBy,
        'DepositForGoodsAcc': depositForGoodsAcc,
        'BankId': bankId,
        'DeliveryNumber': deliveryNumber,
        'BranchCode': branchCode,
        'IdempotencyKey': idempotencyKey,
        'Details': details.map((d) => d.toJson()).toList(),
      };

  Map<String, dynamic> toUpdateJson() => {
        ...toCreateJson(),
        'OrderNumber': orderNumber,
      };

  static double? _d(dynamic v) => (v as num?)?.toDouble();
  static DateTime? _dt(dynamic v) => v == null ? null : DateTime.tryParse(v.toString());
  static List<dynamic>? _list(dynamic v) => v is List ? v : null;

  factory SalesOrder.fromJson(Map<String, dynamic> raw, {SalesDocType docType = SalesDocType.order}) {
    final json = withPascalKeys(raw);
    final detailsJson = (json['orderDetail'] ?? json['Details'] ?? json['OrderDetail']) as List?;
    return SalesOrder(
      docType: docType,
      transType: json['TransType']?.toString(),
      orderDate: _dt(json['OrderDate']),
      orderDueDate: _dt(json['OrderDueDate']),
      orderShipDate: _dt(json['OrderShipDate']),
      orderCancelDate: _dt(json['OrderCancelDate']),
      memorize: json['Memorize'] as bool?,
      purchaseOrderNumber: json['PurchaseOrderNumber']?.toString(),
      taxExemptId: json['TaxExemptId']?.toString(),
      taxGroupId: json['TaxGroupId']?.toString(),
      customerId: json['CustomerId']?.toString(),
      termsId: json['TermsId']?.toString(),
      currencyId: json['CurrencyId']?.toString(),
      currencyExchangeRate: _d(json['CurrencyExchangeRate']),
      subtotal: _d(json['Subtotal']),
      discountPers: _d(json['DiscountPers']),
      discountAmount: _d(json['DiscountAmount']),
      taxPercent: _d(json['TaxPercent']),
      taxAmount: _d(json['TaxAmount']),
      taxableSubTotal: _d(json['TaxableSubTotal']),
      freight: _d(json['Freight']),
      taxFreight: json['TaxFreight'] as bool?,
      handling: _d(json['Handling']),
      advertising: _d(json['Advertising']),
      total: _d(json['Total']),
      salesman: json['Salesman']?.toString(),
      commission: _d(json['Commission']),
      commissionableSales: _d(json['CommissionableSales']),
      comissionalbleCost: _d(json['ComissionalbleCost']),
      customerDropShipment: json['CustomerDropShipment'] as bool?,
      shipMethodId: json['ShipMethodId']?.toString(),
      warehouseId: json['WarehouseId']?.toString(),
      shipForId: json['ShipForId']?.toString(),
      shipToId: json['ShipToId']?.toString(),
      shippingName: json['ShippingName']?.toString(),
      shippingAddress1: json['ShippingAddress1']?.toString(),
      shippingAddress2: json['ShippingAddress2']?.toString(),
      shippingAddress3: json['ShippingAddress3']?.toString(),
      shippingCity: json['ShippingCity']?.toString(),
      shippingState: json['ShippingState']?.toString(),
      shippingZip: json['ShippingZip']?.toString(),
      shippingCountry: json['ShippingCountry']?.toString(),
      serviceStartDate: _dt(json['ServiceStartDate']),
      serviceEndDate: _dt(json['ServiceEndDate']),
      performedBy: json['PerformedBy']?.toString(),
      glsalesAccount: json['GlsalesAccount']?.toString(),
      glcogaccount: json['Glcogaccount']?.toString(),
      paymentMethodId: json['PaymentMethodId']?.toString(),
      amountPaid: _d(json['AmountPaid']),
      balanceDue: _d(json['BalanceDue']),
      undistributedAmount: _d(json['UndistributedAmount']),
      checkNumber: json['CheckNumber']?.toString(),
      checkDate: _dt(json['CheckDate']),
      creditCardTypeId: json['CreditCardTypeId']?.toString(),
      creditCardName: json['CreditCardName']?.toString(),
      creditCardNumber: json['CreditCardNumber']?.toString(),
      creditCardExpDate: _dt(json['CreditCardExpDate']),
      creditCardCsvnumber: json['CreditCardCsvnumber']?.toString(),
      creditCardBillToZip: json['CreditCardBillToZip']?.toString(),
      creditCardValidationCode: json['CreditCardValidationCode']?.toString(),
      creditCardApprovalNumber: json['CreditCardApprovalNumber']?.toString(),
      trackingNumber: json['TrackingNumber']?.toString(),
      invoiceDate: _dt(json['InvoiceDate']),
      masterBillOfLading: json['MasterBillOfLading']?.toString(),
      masterBillOfLadingDate: _dt(json['MasterBillOfLadingDate']),
      trailerNumber: json['TrailerNumber']?.toString(),
      trailerPrefix: json['TrailerPrefix']?.toString(),
      headerMemo1: json['HeaderMemo1']?.toString(),
      headerMemo2: json['HeaderMemo2']?.toString(),
      headerMemo3: json['HeaderMemo3']?.toString(),
      headerMemo4: json['HeaderMemo4']?.toString(),
      headerMemo5: json['HeaderMemo5']?.toString(),
      headerMemo6: json['HeaderMemo6']?.toString(),
      headerMemo7: json['HeaderMemo7']?.toString(),
      headerMemo8: json['HeaderMemo8']?.toString(),
      headerMemo9: json['HeaderMemo9']?.toString(),
      approved: json['Approved'] as bool?,
      approvedBy: json['ApprovedBy']?.toString(),
      depositForGoodsAcc: json['DepositForGoodsAcc']?.toString(),
      bankId: json['BankId']?.toString(),
      deliveryNumber: json['DeliveryNumber']?.toString(),
      branchCode: json['BranchCode']?.toString(),
      orderNumber: json['OrderNumber']?.toString(),
      companyId: json['CompanyId']?.toString(),
      divisionId: json['DivisionId']?.toString(),
      departmentId: json['DepartmentId']?.toString(),
      transactionTypeId: json['TransactionTypeId']?.toString(),
      orderTypeId: json['OrderTypeId']?.toString(),
      systemDate: _dt(json['SystemDate']),
      backordered: json['Backordered'] as bool?,
      picked: json['Picked'] as bool?,
      pickedDate: _dt(json['PickedDate']),
      printed: json['Printed'] as bool?,
      printedDate: _dt(json['PrintedDate']),
      shipped: json['Shipped'] as bool?,
      shipDate: _dt(json['ShipDate']),
      billed: json['Billed'] as bool?,
      billedDate: _dt(json['BilledDate']),
      invoiced: json['Invoiced'] as bool?,
      invoiceNumber: json['InvoiceNumber']?.toString(),
      posted: json['Posted'] as bool?,
      postedDate: _dt(json['PostedDate']),
      allowanceDiscountPerc: _d(json['AllowanceDiscountPerc']),
      cashTendered: _d(json['CashTendered']),
      approvedDate: _dt(json['ApprovedDate']),
      enteredBy: json['EnteredBy']?.toString(),
      lockedBy: json['LockedBy']?.toString(),
      lockTs: _dt(json['LockTs']),
      originalOrderNumber: json['OriginalOrderNumber']?.toString(),
      originalOrderDate: _dt(json['OriginalOrderDate']),
      headerMemo10: json['HeaderMemo10']?.toString(),
      headerMemo11: json['HeaderMemo11']?.toString(),
      headerMemo12: json['HeaderMemo12']?.toString(),
      status: json['Status']?.toString(),
      converted: json['Converted'] as bool?,
      conversionDate: _dt(json['ConversionDate']),
      convertedBy: json['ConvertedBy']?.toString(),
      workFlowTrail: _list(json['WorkFlowTrail']),
      details: detailsJson
              ?.map((d) => OrderDetailLine.fromJson(d as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}
