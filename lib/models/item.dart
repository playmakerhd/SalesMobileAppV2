class InventoryItem {
  final String itemId;
  final String? companyId;
  final String? divisionId;
  final String? departmentId;
  final bool? isActive;
  final String? itemTypeId;
  final String? itemName;
  final String? itemDescription;
  final String? itemLongDescription;
  final String? itemCategoryId;
  final String? itemFamilyId;
  final String? salesDescription;
  final String? purchaseDescription;
  final String? pictureUrl;
  final String? largePictureUrl;
  final double? itemWeight;
  final double? itemWeightMetric;
  final int? itemShipWeight;
  final String? itemUpccode;
  final String? itemEpccode;
  final String? itemRfid;
  final String? itemSize;
  final String? itemSizeCmm;
  final String? itemDimentions;
  final String? itemDimentionsCmm;
  final String? itemColor;
  final String? itemNrfcolor;
  final String? itemStyle;
  final String? itemNrfstyle;
  final String? itemCareInstructions;
  final String? itemDefaultWarehouse;
  final String? itemDefaultWarehouseBin;
  final String? itemLocationX;
  final String? itemLocationY;
  final String? itemLocationZ;
  final String? downloadLocation;
  final String? downloadPassword;
  final String? itemUom;
  final String? glitemSalesAccount;
  final String? glitemCogsaccount;
  final String? glitemInventoryAccount;
  final String? packId;
  final String? currencyId;
  final double? currencyExchangeRate;
  final double? price;
  final String? itemPricingCode;
  final String? pricingMethods;
  final bool? taxable;
  final String? vendorId;
  final String? leadTime;
  final String? leadTimeUnit;
  final double? reOrderLevel;
  final double? reOrderQty;
  final int? buildTime;
  final String? buildTimeUnit;
  final int? useageRate;
  final String? useageRateUnit;
  final int? salesForecast;
  final String? salesForecastUnit;
  final int? calculatedCover;
  final String? calculatedCoverUnits;
  final bool? isAssembly;
  final String? itemAssembly;
  final double? lifo;
  final double? lifovalue;
  final double? lifocost;
  final double? average;
  final double? averageValue;
  final double? averageCost;
  final double? fifo;
  final double? fifovalue;
  final double? fifocost;
  final double? expected;
  final double? expectedValue;
  final double? expectedCost;
  final double? landed;
  final double? landedValue;
  final double? landedCost;
  final double? other;
  final double? otherValue;
  final double? otherCost;
  final bool? commissionable;
  final int? commissionType;
  final double? commissionPerc;
  final bool? approved;
  final String? approvedBy;
  final DateTime? approvedDate;
  final String? enteredBy;
  final String? taxGroupId;
  final double? taxPercent;
  final String? lockedBy;
  final DateTime? lockTs;
  final bool? isSerialLotItem;
  final bool? isWarrantyItem;
  final int? warrantyPeriod;
  final double? minimumQty;
  final DateTime? lastEditDate;
  final DateTime? creationDate;
  final String? glitemFreightAccount;
  final String? glitemHandlingAccount;
  final bool? allowPurchaseTrans;
  final bool? allowSalesTrans;
  final bool? allowInventoryTrans;
  final double? toleranceLevel;
  final String? branchCode;
  final bool? enforceQualityAssuranceOnPo;
  final bool? isPack;
  final bool? allowPack;
  final double? minimumQtyForPacking;
  final String? projectId;
  final bool? isFarmItem;
  final bool? isLiveStock;

  final Map<String, dynamic> raw;

  String? get description {
    final direct = itemName ?? itemDescription ?? itemLongDescription ?? salesDescription ?? purchaseDescription;
    if (direct != null && direct.trim().isNotEmpty) return direct;
    for (final key in const [
      'Description',
      'description',
      'ItemDesc',
      'itemDesc',
      'Name',
      'name',
    ]) {
      final v = raw[key];
      if (v is String && v.trim().isNotEmpty) return v;
    }
    return null;
  }

  double? get unitPrice => price;

  InventoryItem({
    required this.itemId,
    this.companyId,
    this.divisionId,
    this.departmentId,
    this.isActive,
    this.itemTypeId,
    this.itemName,
    this.itemDescription,
    this.itemLongDescription,
    this.itemCategoryId,
    this.itemFamilyId,
    this.salesDescription,
    this.purchaseDescription,
    this.pictureUrl,
    this.largePictureUrl,
    this.itemWeight,
    this.itemWeightMetric,
    this.itemShipWeight,
    this.itemUpccode,
    this.itemEpccode,
    this.itemRfid,
    this.itemSize,
    this.itemSizeCmm,
    this.itemDimentions,
    this.itemDimentionsCmm,
    this.itemColor,
    this.itemNrfcolor,
    this.itemStyle,
    this.itemNrfstyle,
    this.itemCareInstructions,
    this.itemDefaultWarehouse,
    this.itemDefaultWarehouseBin,
    this.itemLocationX,
    this.itemLocationY,
    this.itemLocationZ,
    this.downloadLocation,
    this.downloadPassword,
    this.itemUom,
    this.glitemSalesAccount,
    this.glitemCogsaccount,
    this.glitemInventoryAccount,
    this.packId,
    this.currencyId,
    this.currencyExchangeRate,
    this.price,
    this.itemPricingCode,
    this.pricingMethods,
    this.taxable,
    this.vendorId,
    this.leadTime,
    this.leadTimeUnit,
    this.reOrderLevel,
    this.reOrderQty,
    this.buildTime,
    this.buildTimeUnit,
    this.useageRate,
    this.useageRateUnit,
    this.salesForecast,
    this.salesForecastUnit,
    this.calculatedCover,
    this.calculatedCoverUnits,
    this.isAssembly,
    this.itemAssembly,
    this.lifo,
    this.lifovalue,
    this.lifocost,
    this.average,
    this.averageValue,
    this.averageCost,
    this.fifo,
    this.fifovalue,
    this.fifocost,
    this.expected,
    this.expectedValue,
    this.expectedCost,
    this.landed,
    this.landedValue,
    this.landedCost,
    this.other,
    this.otherValue,
    this.otherCost,
    this.commissionable,
    this.commissionType,
    this.commissionPerc,
    this.approved,
    this.approvedBy,
    this.approvedDate,
    this.enteredBy,
    this.taxGroupId,
    this.taxPercent,
    this.lockedBy,
    this.lockTs,
    this.isSerialLotItem,
    this.isWarrantyItem,
    this.warrantyPeriod,
    this.minimumQty,
    this.lastEditDate,
    this.creationDate,
    this.glitemFreightAccount,
    this.glitemHandlingAccount,
    this.allowPurchaseTrans,
    this.allowSalesTrans,
    this.allowInventoryTrans,
    this.toleranceLevel,
    this.branchCode,
    this.enforceQualityAssuranceOnPo,
    this.isPack,
    this.allowPack,
    this.minimumQtyForPacking,
    this.projectId,
    this.isFarmItem,
    this.isLiveStock,
    required this.raw,
  });

  static double? _d(dynamic v) => (v as num?)?.toDouble();
  static int? _i(dynamic v) => (v as num?)?.toInt();
  static DateTime? _dt(dynamic v) => v == null ? null : DateTime.tryParse(v.toString());

  static dynamic _v(Map<String, dynamic> json, String pascalKey) {
    if (json.containsKey(pascalKey)) return json[pascalKey];
    final camelKey = pascalKey[0].toLowerCase() + pascalKey.substring(1);
    return json[camelKey];
  }

  factory InventoryItem.fromJson(Map<String, dynamic> json) => InventoryItem(
        itemId: _v(json, 'ItemId')?.toString() ?? _v(json, 'ItemID')?.toString() ?? '',
        companyId: _v(json, 'CompanyId')?.toString(),
        divisionId: _v(json, 'DivisionId')?.toString(),
        departmentId: _v(json, 'DepartmentId')?.toString(),
        isActive: _v(json, 'IsActive') as bool?,
        itemTypeId: _v(json, 'ItemTypeId')?.toString(),
        itemName: _v(json, 'ItemName')?.toString(),
        itemDescription: _v(json, 'ItemDescription')?.toString(),
        itemLongDescription: _v(json, 'ItemLongDescription')?.toString(),
        itemCategoryId: _v(json, 'ItemCategoryId')?.toString(),
        itemFamilyId: _v(json, 'ItemFamilyId')?.toString(),
        salesDescription: _v(json, 'SalesDescription')?.toString(),
        purchaseDescription: _v(json, 'PurchaseDescription')?.toString(),
        pictureUrl: _v(json, 'PictureUrl')?.toString(),
        largePictureUrl: _v(json, 'LargePictureUrl')?.toString(),
        itemWeight: _d(_v(json, 'ItemWeight')),
        itemWeightMetric: _d(_v(json, 'ItemWeightMetric')),
        itemShipWeight: _i(_v(json, 'ItemShipWeight')),
        itemUpccode: _v(json, 'ItemUpccode')?.toString(),
        itemEpccode: _v(json, 'ItemEpccode')?.toString(),
        itemRfid: _v(json, 'ItemRfid')?.toString(),
        itemSize: _v(json, 'ItemSize')?.toString(),
        itemSizeCmm: _v(json, 'ItemSizeCmm')?.toString(),
        itemDimentions: _v(json, 'ItemDimentions')?.toString(),
        itemDimentionsCmm: _v(json, 'ItemDimentionsCmm')?.toString(),
        itemColor: _v(json, 'ItemColor')?.toString(),
        itemNrfcolor: _v(json, 'ItemNrfcolor')?.toString(),
        itemStyle: _v(json, 'ItemStyle')?.toString(),
        itemNrfstyle: _v(json, 'ItemNrfstyle')?.toString(),
        itemCareInstructions: _v(json, 'ItemCareInstructions')?.toString(),
        itemDefaultWarehouse: _v(json, 'ItemDefaultWarehouse')?.toString(),
        itemDefaultWarehouseBin: _v(json, 'ItemDefaultWarehouseBin')?.toString(),
        itemLocationX: _v(json, 'ItemLocationX')?.toString(),
        itemLocationY: _v(json, 'ItemLocationY')?.toString(),
        itemLocationZ: _v(json, 'ItemLocationZ')?.toString(),
        downloadLocation: _v(json, 'DownloadLocation')?.toString(),
        downloadPassword: _v(json, 'DownloadPassword')?.toString(),
        itemUom: _v(json, 'ItemUom')?.toString(),
        glitemSalesAccount: _v(json, 'GlitemSalesAccount')?.toString(),
        glitemCogsaccount: _v(json, 'GlitemCogsaccount')?.toString(),
        glitemInventoryAccount: _v(json, 'GlitemInventoryAccount')?.toString(),
        packId: _v(json, 'PackId')?.toString(),
        currencyId: _v(json, 'CurrencyId')?.toString(),
        currencyExchangeRate: _d(_v(json, 'CurrencyExchangeRate')),
        price: _d(_v(json, 'Price')),
        itemPricingCode: _v(json, 'ItemPricingCode')?.toString(),
        pricingMethods: _v(json, 'PricingMethods')?.toString(),
        taxable: _v(json, 'Taxable') as bool?,
        vendorId: _v(json, 'VendorId')?.toString(),
        leadTime: _v(json, 'LeadTime')?.toString(),
        leadTimeUnit: _v(json, 'LeadTimeUnit')?.toString(),
        reOrderLevel: _d(_v(json, 'ReOrderLevel')),
        reOrderQty: _d(_v(json, 'ReOrderQty')),
        buildTime: _i(_v(json, 'BuildTime')),
        buildTimeUnit: _v(json, 'BuildTimeUnit')?.toString(),
        useageRate: _i(_v(json, 'UseageRate')),
        useageRateUnit: _v(json, 'UseageRateUnit')?.toString(),
        salesForecast: _i(_v(json, 'SalesForecast')),
        salesForecastUnit: _v(json, 'SalesForecastUnit')?.toString(),
        calculatedCover: _i(_v(json, 'CalculatedCover')),
        calculatedCoverUnits: _v(json, 'CalculatedCoverUnits')?.toString(),
        isAssembly: _v(json, 'IsAssembly') as bool?,
        itemAssembly: _v(json, 'ItemAssembly')?.toString(),
        lifo: _d(_v(json, 'Lifo')),
        lifovalue: _d(_v(json, 'Lifovalue')),
        lifocost: _d(_v(json, 'Lifocost')),
        average: _d(_v(json, 'Average')),
        averageValue: _d(_v(json, 'AverageValue')),
        averageCost: _d(_v(json, 'AverageCost')),
        fifo: _d(_v(json, 'Fifo')),
        fifovalue: _d(_v(json, 'Fifovalue')),
        fifocost: _d(_v(json, 'Fifocost')),
        expected: _d(_v(json, 'Expected')),
        expectedValue: _d(_v(json, 'ExpectedValue')),
        expectedCost: _d(_v(json, 'ExpectedCost')),
        landed: _d(_v(json, 'Landed')),
        landedValue: _d(_v(json, 'LandedValue')),
        landedCost: _d(_v(json, 'LandedCost')),
        other: _d(_v(json, 'Other')),
        otherValue: _d(_v(json, 'OtherValue')),
        otherCost: _d(_v(json, 'OtherCost')),
        commissionable: _v(json, 'Commissionable') as bool?,
        commissionType: _i(_v(json, 'CommissionType')),
        commissionPerc: _d(_v(json, 'CommissionPerc')),
        approved: _v(json, 'Approved') as bool?,
        approvedBy: _v(json, 'ApprovedBy')?.toString(),
        approvedDate: _dt(_v(json, 'ApprovedDate')),
        enteredBy: _v(json, 'EnteredBy')?.toString(),
        taxGroupId: _v(json, 'TaxGroupId')?.toString(),
        taxPercent: _d(_v(json, 'TaxPercent')),
        lockedBy: _v(json, 'LockedBy')?.toString(),
        lockTs: _dt(_v(json, 'LockTs')),
        isSerialLotItem: _v(json, 'IsSerialLotItem') as bool?,
        isWarrantyItem: _v(json, 'IsWarrantyItem') as bool?,
        warrantyPeriod: _i(_v(json, 'WarrantyPeriod')),
        minimumQty: _d(_v(json, 'MinimumQty')),
        lastEditDate: _dt(_v(json, 'LastEditDate')),
        creationDate: _dt(_v(json, 'CreationDate')),
        glitemFreightAccount: _v(json, 'GlitemFreightAccount')?.toString(),
        glitemHandlingAccount: _v(json, 'GlitemHandlingAccount')?.toString(),
        allowPurchaseTrans: _v(json, 'AllowPurchaseTrans') as bool?,
        allowSalesTrans: _v(json, 'AllowSalesTrans') as bool?,
        allowInventoryTrans: _v(json, 'AllowInventoryTrans') as bool?,
        toleranceLevel: _d(_v(json, 'ToleranceLevel')),
        branchCode: _v(json, 'BranchCode')?.toString(),
        enforceQualityAssuranceOnPo: _v(json, 'EnforceQualityAssuranceOnPo') as bool?,
        isPack: _v(json, 'IsPack') as bool?,
        allowPack: _v(json, 'AllowPack') as bool?,
        minimumQtyForPacking: _d(_v(json, 'MinimumQtyForPacking')),
        projectId: _v(json, 'ProjectId')?.toString(),
        isFarmItem: _v(json, 'IsFarmItem') as bool?,
        isLiveStock: _v(json, 'IsLiveStock') as bool?,
        raw: json,
      );
}
