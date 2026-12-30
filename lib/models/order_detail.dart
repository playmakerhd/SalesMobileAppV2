import '../core/json_keys.dart';

class OrderDetailLine {
  String? itemId;
  String? itemUpccode;
  String? warehouseId;
  String? warehouseBinId;
  String? serialNumber;
  String? description;
  double orderQty;
  String? itemUom;
  double? itemWeight;
  double? discountPerc;
  bool? taxable;
  String? currencyId;
  double? currencyExchangeRate;
  double? itemCost;
  double? itemUnitPrice;
  String? taxGroupId;
  double? taxAmount;
  double? taxPercent;
  double? subTotal;
  double? total;
  double? totalWeight;
  String? glsalesAccount;
  String? glcogaccount;
  String? projectId;
  String? trackingNumber;
  String? attributeId;
  String? palletLevel;
  String? cartonLevel;
  String? packLevelA;
  String? packLevelB;
  String? packLevelC;
  DateTime? scheduledStartDate;
  DateTime? scheduledEndDate;
  DateTime? serviceStartDate;
  DateTime? serviceEndDate;
  String? performedBy;
  String? pageNumber;
  String? detailMemo2;
  String? detailMemo3;
  String? detailMemo4;
  String? detailMemo5;
  String? deliveryNumber;
  String? glanalysisType1;
  String? glanalysisType2;
  String? assetId;
  String? multipleDiscountGroupId;
  double? multipleDiscountAmount;
  double? multipleDiscountPercent;
  double? discountAmount;
  bool? markUponCost;
  double? markUpRate;
  double? itemUnitCost;
  String? branchCode;
  String? productTypeId;
  String? advertTypeId;
  DateTime? invoicedDate;
  double? invoicedQty;

  String? companyId;
  String? divisionId;
  String? departmentId;
  String? orderNumber;
  double? orderLineNumber;
  bool? backOrdered;
  double? backOrderQyyty;
  String? lockedBy;
  DateTime? lockTs;
  bool? invoiced;
  bool? backOrderBooked;
  DateTime? backOrderBookedDate;
  String? backOrderBookedBy;

  OrderDetailLine({
    this.itemId,
    this.itemUpccode,
    this.warehouseId,
    this.warehouseBinId,
    this.serialNumber,
    this.description,
    this.orderQty = 1,
    this.itemUom,
    this.itemWeight,
    this.discountPerc,
    this.taxable,
    this.currencyId,
    this.currencyExchangeRate,
    this.itemCost,
    this.itemUnitPrice,
    this.taxGroupId,
    this.taxAmount,
    this.taxPercent,
    this.subTotal,
    this.total,
    this.totalWeight,
    this.glsalesAccount,
    this.glcogaccount,
    this.projectId,
    this.trackingNumber,
    this.attributeId,
    this.palletLevel,
    this.cartonLevel,
    this.packLevelA,
    this.packLevelB,
    this.packLevelC,
    this.scheduledStartDate,
    this.scheduledEndDate,
    this.serviceStartDate,
    this.serviceEndDate,
    this.performedBy,
    this.pageNumber,
    this.detailMemo2,
    this.detailMemo3,
    this.detailMemo4,
    this.detailMemo5,
    this.deliveryNumber,
    this.glanalysisType1,
    this.glanalysisType2,
    this.assetId,
    this.multipleDiscountGroupId,
    this.multipleDiscountAmount,
    this.multipleDiscountPercent,
    this.discountAmount,
    this.markUponCost,
    this.markUpRate,
    this.itemUnitCost,
    this.branchCode,
    this.productTypeId,
    this.advertTypeId,
    this.invoicedDate,
    this.invoicedQty,
    this.companyId,
    this.divisionId,
    this.departmentId,
    this.orderNumber,
    this.orderLineNumber,
    this.backOrdered,
    this.backOrderQyyty,
    this.lockedBy,
    this.lockTs,
    this.invoiced,
    this.backOrderBooked,
    this.backOrderBookedDate,
    this.backOrderBookedBy,
  });

  static double? _d(dynamic v) => (v as num?)?.toDouble();
  static DateTime? _dt(dynamic v) => v == null ? null : DateTime.tryParse(v.toString());

  static String? _dateOnly(DateTime? v) =>
      v == null ? null : DateTime(v.year, v.month, v.day).toIso8601String();

  OrderDetailLine repeated() => OrderDetailLine(
        itemId: itemId,
        itemUpccode: itemUpccode,
        description: description,
        itemUom: itemUom,
        itemUnitPrice: itemUnitPrice,
        taxable: taxable,
      );

  factory OrderDetailLine.fromJson(Map<String, dynamic> raw) =>
      OrderDetailLine._fromPascal(withPascalKeys(raw));

  factory OrderDetailLine._fromPascal(Map<String, dynamic> json) => OrderDetailLine(
        itemId: json['ItemId']?.toString(),
        itemUpccode: json['ItemUpccode']?.toString(),
        warehouseId: json['WarehouseId']?.toString(),
        warehouseBinId: json['WarehouseBinId']?.toString(),
        serialNumber: json['SerialNumber']?.toString(),
        description: json['Description']?.toString(),
        orderQty: _d(json['OrderQty']) ?? 1,
        itemUom: json['ItemUom']?.toString(),
        itemWeight: _d(json['ItemWeight']),
        discountPerc: _d(json['DiscountPerc']),
        taxable: json['Taxable'] as bool?,
        currencyId: json['CurrencyId']?.toString(),
        currencyExchangeRate: _d(json['CurrencyExchangeRate']),
        itemCost: _d(json['ItemCost']),
        itemUnitPrice: _d(json['ItemUnitPrice']),
        taxGroupId: json['TaxGroupId']?.toString(),
        taxAmount: _d(json['TaxAmount']),
        taxPercent: _d(json['TaxPercent']),
        subTotal: _d(json['SubTotal']),
        total: _d(json['Total']),
        totalWeight: _d(json['TotalWeight']),
        glsalesAccount: json['GlsalesAccount']?.toString(),
        glcogaccount: json['Glcogaccount']?.toString(),
        projectId: json['ProjectId']?.toString(),
        trackingNumber: json['TrackingNumber']?.toString(),
        attributeId: json['AttributeId']?.toString(),
        palletLevel: json['PalletLevel']?.toString(),
        cartonLevel: json['CartonLevel']?.toString(),
        packLevelA: json['PackLevelA']?.toString(),
        packLevelB: json['PackLevelB']?.toString(),
        packLevelC: json['PackLevelC']?.toString(),
        scheduledStartDate: _dt(json['ScheduledStartDate']),
        scheduledEndDate: _dt(json['ScheduledEndDate']),
        serviceStartDate: _dt(json['ServiceStartDate']),
        serviceEndDate: _dt(json['ServiceEndDate']),
        performedBy: json['PerformedBy']?.toString(),
        pageNumber: json['PageNumber']?.toString(),
        detailMemo2: json['DetailMemo2']?.toString(),
        detailMemo3: json['DetailMemo3']?.toString(),
        detailMemo4: json['DetailMemo4']?.toString(),
        detailMemo5: json['DetailMemo5']?.toString(),
        deliveryNumber: json['DeliveryNumber']?.toString(),
        glanalysisType1: json['GlanalysisType1']?.toString(),
        glanalysisType2: json['GlanalysisType2']?.toString(),
        assetId: json['AssetId']?.toString(),
        multipleDiscountGroupId: json['MultipleDiscountGroupId']?.toString(),
        multipleDiscountAmount: _d(json['MultipleDiscountAmount']),
        multipleDiscountPercent: _d(json['MultipleDiscountPercent']),
        discountAmount: _d(json['DiscountAmount']),
        markUponCost: json['MarkUponCost'] as bool?,
        markUpRate: _d(json['MarkUpRate']),
        itemUnitCost: _d(json['ItemUnitCost']),
        branchCode: json['BranchCode']?.toString(),
        productTypeId: json['ProductTypeId']?.toString(),
        advertTypeId: json['AdvertTypeId']?.toString(),
        invoicedDate: _dt(json['InvoicedDate']),
        invoicedQty: _d(json['InvoicedQty']),
        companyId: json['CompanyId']?.toString(),
        divisionId: json['DivisionId']?.toString(),
        departmentId: json['DepartmentId']?.toString(),
        orderNumber: json['OrderNumber']?.toString(),
        orderLineNumber: _d(json['OrderLineNumber']),
        backOrdered: json['BackOrdered'] as bool?,
        backOrderQyyty: _d(json['BackOrderQyyty']),
        lockedBy: json['LockedBy']?.toString(),
        lockTs: _dt(json['LockTs']),
        invoiced: json['Invoiced'] as bool?,
        backOrderBooked: json['BackOrderBooked'] as bool?,
        backOrderBookedDate: _dt(json['BackOrderBookedDate']),
        backOrderBookedBy: json['BackOrderBookedBy']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'ItemId': itemId,
        'ItemUpccode': itemUpccode,
        'WarehouseId': warehouseId,
        'WarehouseBinId': warehouseBinId,
        'SerialNumber': serialNumber,
        'Description': description,
        'OrderQty': orderQty,
        'ItemUom': itemUom,
        'ItemWeight': itemWeight,
        'DiscountPerc': discountPerc,
        'Taxable': taxable,
        'CurrencyId': currencyId,
        'CurrencyExchangeRate': currencyExchangeRate,
        'ItemCost': itemCost,
        'ItemUnitPrice': itemUnitPrice,
        'TaxGroupId': taxGroupId,
        'TaxAmount': taxAmount,
        'TaxPercent': taxPercent,
        'SubTotal': subTotal,
        'Total': total,
        'TotalWeight': totalWeight,
        'GlsalesAccount': glsalesAccount,
        'Glcogaccount': glcogaccount,
        'ProjectId': projectId,
        'TrackingNumber': trackingNumber,
        'AttributeId': attributeId,
        'PalletLevel': palletLevel,
        'CartonLevel': cartonLevel,
        'PackLevelA': packLevelA,
        'PackLevelB': packLevelB,
        'PackLevelC': packLevelC,
        'ScheduledStartDate': scheduledStartDate?.toIso8601String(),
        'ScheduledEndDate': scheduledEndDate?.toIso8601String(),
        'ServiceStartDate': serviceStartDate?.toIso8601String(),
        'ServiceEndDate': serviceEndDate?.toIso8601String(),
        'PerformedBy': performedBy,
        'PageNumber': pageNumber,
        'DetailMemo2': detailMemo2,
        'DetailMemo3': detailMemo3,
        'DetailMemo4': detailMemo4,
        'DetailMemo5': detailMemo5,
        'DeliveryNumber': deliveryNumber,
        'GlanalysisType1': glanalysisType1,
        'GlanalysisType2': glanalysisType2,
        'AssetId': assetId,
        'MultipleDiscountGroupId': multipleDiscountGroupId,
        'MultipleDiscountAmount': multipleDiscountAmount,
        'MultipleDiscountPercent': multipleDiscountPercent,
        'DiscountAmount': discountAmount,
        'MarkUponCost': markUponCost,
        'MarkUpRate': markUpRate,
        'ItemUnitCost': itemUnitCost,
        'BranchCode': branchCode,
        'ProductTypeId': productTypeId,
        'AdvertTypeId': advertTypeId,
        'InvoicedDate': _dateOnly(invoicedDate),
        'InvoicedQty': invoicedQty,
      };

  double get lineTotal => (itemUnitPrice ?? 0) * orderQty;
}
