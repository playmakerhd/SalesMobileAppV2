import '../core/json_keys.dart';

class Customer {
  final String? customerId;
  final String? accountStatus;
  final String? customerName;
  final String? customerClass;
  final String? customerAddress1;
  final String? customerAddress2;
  final String? customerAddress3;
  final String? customerCity;
  final String? customerState;
  final String? customerZip;
  final String? customerCountry;
  final String? customerPhone;
  final String? customerFax;
  final String? customerEmail;
  final String? customerWebPage;
  final String? customerLogin;
  final DateTime? customerPasswordDate;
  final bool? customerPasswordExpires;
  final int? customerPasswordExpiresDate;
  final String? customerFirstName;
  final String? customerLastName;
  final String? customerSalutation;
  final String? attention;
  final String? customerTypeId;
  final String? taxIdno;
  final String? vattaxIdnumber;
  final String? vatTaxOtherNumber;
  final String? currencyId;
  final String? glsalesAccount;
  final String? termsId;
  final String? termsStart;
  final String? employeeId;
  final String? taxGroupId;
  final String? priceMethod;
  final String? priceMatrix;
  final DateTime? priceMatrixCurrent;
  final String? creditRating;
  final double? creditLimit;
  final String? creditComments;
  final String? paymentDay;
  final DateTime? approvalDate;
  final DateTime? customerSince;
  final bool? sendCreditMemos;
  final bool? sendDebitMemos;
  final bool? statements;
  final String? statementCycleCode;
  final String? customerSpecialInstructions;
  final String? customerShipToId;
  final String? customerShipForId;
  final String? shipMethodId;
  final String? warehouseId;
  final String? routingInfo1;
  final String? routingInfo2;
  final String? routingInfo3;
  final DateTime? routingInfoCurrent;
  final String? freightPayment;
  final bool? pickTicketsNeeded;
  final bool? packingListNeeded;
  final bool? specialLabelsNeeded;
  final bool? customerItemCodes;
  final bool? confirmBeforeShipping;
  final bool? backorders;
  final bool? useStoreNumbers;
  final bool? useDepartmentNumbers;
  final String? specialShippingInstructions;
  final String? routingNotes;
  final bool? applyRebate;
  final double? rebateAmount;
  final String? rebateGlaccount;
  final String? rebateAmountNotes;
  final bool? applyNewStore;
  final double? newStoreDiscount;
  final String? newStoreGlaccount;
  final String? newStoreDiscountNotes;
  final bool? applyWarehouse;
  final double? warehouseAllowance;
  final String? warehouseGlaccount;
  final String? warehouseAllowanceNotes;
  final bool? applyAdvertising;
  final double? advertisingDiscount;
  final String? advertisingGlaccount;
  final String? advertisingDiscountNotes;
  final bool? applyManualAdvert;
  final double? manualAdvertising;
  final String? manualAdvertisingGlaccount;
  final String? manualAdvertisingNotes;
  final bool? applyTrade;
  final double? tradeDiscount;
  final String? tradeDiscountGlaccount;
  final String? tradeDiscountNotes;
  final String? specialTerms;
  final bool? edipurchaseOrders;
  final bool? ediinvoices;
  final bool? edipayments;
  final bool? ediorderStatus;
  final bool? edishippingNotices;
  final String? approvedBy;
  final String? customerRegionId;
  final String? customerSourceId;
  final String? customerIndustryId;
  final bool? confirmed;
  final DateTime? firstContacted;
  final DateTime? lastFollowUp;
  final DateTime? nextFollowUp;
  final bool? referedByExistingCustomer;
  final String? referedBy;
  final DateTime? referedDate;
  final String? referalUrl;
  final bool? hot;
  final String? primaryInterest;
  final String? branchCode;
  final bool? knowYourCustomer;
  final bool? smsalert;
  final bool? emailAlert;

  final bool? approved;
  final DateTime? approvedDate;
  final String? enteredBy;
  final bool? convertedFromVendor;
  final bool? convertedFromLead;
  final String? lockedBy;
  final DateTime? lockTs;
  final DateTime? systemDate;
  final double? accountBalance;

  final Map<String, dynamic>? customerFinancials;
  final List<dynamic>? customerComments;
  final List<dynamic>? customerShipToLocations;
  final List<dynamic>? customerShipForLocations;
  final List<dynamic>? customerCreditReferences;
  final List<dynamic>? workFlowTrail;

  final Map<String, dynamic> raw;

  String? get name => customerName;
  String? get city => customerCity;
  String? get telephone => customerPhone;

  Customer({
    this.customerId,
    this.accountStatus,
    this.customerName,
    this.customerClass,
    this.customerAddress1,
    this.customerAddress2,
    this.customerAddress3,
    this.customerCity,
    this.customerState,
    this.customerZip,
    this.customerCountry,
    this.customerPhone,
    this.customerFax,
    this.customerEmail,
    this.customerWebPage,
    this.customerLogin,
    this.customerPasswordDate,
    this.customerPasswordExpires,
    this.customerPasswordExpiresDate,
    this.customerFirstName,
    this.customerLastName,
    this.customerSalutation,
    this.attention,
    this.customerTypeId,
    this.taxIdno,
    this.vattaxIdnumber,
    this.vatTaxOtherNumber,
    this.currencyId,
    this.glsalesAccount,
    this.termsId,
    this.termsStart,
    this.employeeId,
    this.taxGroupId,
    this.priceMethod,
    this.priceMatrix,
    this.priceMatrixCurrent,
    this.creditRating,
    this.creditLimit,
    this.creditComments,
    this.paymentDay,
    this.approvalDate,
    this.customerSince,
    this.sendCreditMemos,
    this.sendDebitMemos,
    this.statements,
    this.statementCycleCode,
    this.customerSpecialInstructions,
    this.customerShipToId,
    this.customerShipForId,
    this.shipMethodId,
    this.warehouseId,
    this.routingInfo1,
    this.routingInfo2,
    this.routingInfo3,
    this.routingInfoCurrent,
    this.freightPayment,
    this.pickTicketsNeeded,
    this.packingListNeeded,
    this.specialLabelsNeeded,
    this.customerItemCodes,
    this.confirmBeforeShipping,
    this.backorders,
    this.useStoreNumbers,
    this.useDepartmentNumbers,
    this.specialShippingInstructions,
    this.routingNotes,
    this.applyRebate,
    this.rebateAmount,
    this.rebateGlaccount,
    this.rebateAmountNotes,
    this.applyNewStore,
    this.newStoreDiscount,
    this.newStoreGlaccount,
    this.newStoreDiscountNotes,
    this.applyWarehouse,
    this.warehouseAllowance,
    this.warehouseGlaccount,
    this.warehouseAllowanceNotes,
    this.applyAdvertising,
    this.advertisingDiscount,
    this.advertisingGlaccount,
    this.advertisingDiscountNotes,
    this.applyManualAdvert,
    this.manualAdvertising,
    this.manualAdvertisingGlaccount,
    this.manualAdvertisingNotes,
    this.applyTrade,
    this.tradeDiscount,
    this.tradeDiscountGlaccount,
    this.tradeDiscountNotes,
    this.specialTerms,
    this.edipurchaseOrders,
    this.ediinvoices,
    this.edipayments,
    this.ediorderStatus,
    this.edishippingNotices,
    this.approvedBy,
    this.customerRegionId,
    this.customerSourceId,
    this.customerIndustryId,
    this.confirmed,
    this.firstContacted,
    this.lastFollowUp,
    this.nextFollowUp,
    this.referedByExistingCustomer,
    this.referedBy,
    this.referedDate,
    this.referalUrl,
    this.hot,
    this.primaryInterest,
    this.branchCode,
    this.knowYourCustomer,
    this.smsalert,
    this.emailAlert,
    this.approved,
    this.approvedDate,
    this.enteredBy,
    this.convertedFromVendor,
    this.convertedFromLead,
    this.lockedBy,
    this.lockTs,
    this.systemDate,
    this.accountBalance,
    this.customerFinancials,
    this.customerComments,
    this.customerShipToLocations,
    this.customerShipForLocations,
    this.customerCreditReferences,
    this.workFlowTrail,
    required this.raw,
  });

  static double? _d(dynamic v) => (v as num?)?.toDouble();
  static int? _i(dynamic v) => (v as num?)?.toInt();
  static DateTime? _dt(dynamic v) => v == null ? null : DateTime.tryParse(v.toString());
  static List<dynamic>? _list(dynamic v) => v is List ? v : null;

  factory Customer.fromJson(Map<String, dynamic> raw) {
    final json = withPascalKeys(raw);
    return Customer(
      customerId: json['CustomerId']?.toString() ?? json['customerId']?.toString(),
      accountStatus: json['AccountStatus']?.toString(),
      customerName: json['CustomerName']?.toString() ?? json['Name']?.toString(),
      customerClass: json['CustomerClass']?.toString(),
      customerAddress1: json['CustomerAddress1']?.toString(),
      customerAddress2: json['CustomerAddress2']?.toString(),
      customerAddress3: json['CustomerAddress3']?.toString(),
      customerCity: json['CustomerCity']?.toString() ?? json['City']?.toString(),
      customerState: json['CustomerState']?.toString(),
      customerZip: json['CustomerZip']?.toString(),
      customerCountry: json['CustomerCountry']?.toString(),
      customerPhone: json['CustomerPhone']?.toString() ?? json['Telephone']?.toString() ?? json['Phone']?.toString(),
      customerFax: json['CustomerFax']?.toString(),
      customerEmail: json['CustomerEmail']?.toString(),
      customerWebPage: json['CustomerWebPage']?.toString(),
      customerLogin: json['CustomerLogin']?.toString(),
      customerPasswordDate: _dt(json['CustomerPasswordDate']),
      customerPasswordExpires: json['CustomerPasswordExpires'] as bool?,
      customerPasswordExpiresDate: _i(json['CustomerPasswordExpiresDate']),
      customerFirstName: json['CustomerFirstName']?.toString(),
      customerLastName: json['CustomerLastName']?.toString(),
      customerSalutation: json['CustomerSalutation']?.toString(),
      attention: json['Attention']?.toString(),
      customerTypeId: json['CustomerTypeId']?.toString(),
      taxIdno: json['TaxIdno']?.toString(),
      vattaxIdnumber: json['VattaxIdnumber']?.toString(),
      vatTaxOtherNumber: json['VatTaxOtherNumber']?.toString(),
      currencyId: json['CurrencyId']?.toString(),
      glsalesAccount: json['GlsalesAccount']?.toString(),
      termsId: json['TermsId']?.toString(),
      termsStart: json['TermsStart']?.toString(),
      employeeId: json['EmployeeId']?.toString(),
      taxGroupId: json['TaxGroupId']?.toString(),
      priceMethod: json['PriceMethod']?.toString(),
      priceMatrix: json['PriceMatrix']?.toString(),
      priceMatrixCurrent: _dt(json['PriceMatrixCurrent']),
      creditRating: json['CreditRating']?.toString(),
      creditLimit: _d(json['CreditLimit']),
      creditComments: json['CreditComments']?.toString(),
      paymentDay: json['PaymentDay']?.toString(),
      approvalDate: _dt(json['ApprovalDate']),
      customerSince: _dt(json['CustomerSince']),
      sendCreditMemos: json['SendCreditMemos'] as bool?,
      sendDebitMemos: json['SendDebitMemos'] as bool?,
      statements: json['Statements'] as bool?,
      statementCycleCode: json['StatementCycleCode']?.toString(),
      customerSpecialInstructions: json['CustomerSpecialInstructions']?.toString(),
      customerShipToId: json['CustomerShipToId']?.toString(),
      customerShipForId: json['CustomerShipForId']?.toString(),
      shipMethodId: json['ShipMethodId']?.toString(),
      warehouseId: json['WarehouseId']?.toString(),
      routingInfo1: json['RoutingInfo1']?.toString(),
      routingInfo2: json['RoutingInfo2']?.toString(),
      routingInfo3: json['RoutingInfo3']?.toString(),
      routingInfoCurrent: _dt(json['RoutingInfoCurrent']),
      freightPayment: json['FreightPayment']?.toString(),
      pickTicketsNeeded: json['PickTicketsNeeded'] as bool?,
      packingListNeeded: json['PackingListNeeded'] as bool?,
      specialLabelsNeeded: json['SpecialLabelsNeeded'] as bool?,
      customerItemCodes: json['CustomerItemCodes'] as bool?,
      confirmBeforeShipping: json['ConfirmBeforeShipping'] as bool?,
      backorders: json['Backorders'] as bool?,
      useStoreNumbers: json['UseStoreNumbers'] as bool?,
      useDepartmentNumbers: json['UseDepartmentNumbers'] as bool?,
      specialShippingInstructions: json['SpecialShippingInstructions']?.toString(),
      routingNotes: json['RoutingNotes']?.toString(),
      applyRebate: json['ApplyRebate'] as bool?,
      rebateAmount: _d(json['RebateAmount']),
      rebateGlaccount: json['RebateGlaccount']?.toString(),
      rebateAmountNotes: json['RebateAmountNotes']?.toString(),
      applyNewStore: json['ApplyNewStore'] as bool?,
      newStoreDiscount: _d(json['NewStoreDiscount']),
      newStoreGlaccount: json['NewStoreGlaccount']?.toString(),
      newStoreDiscountNotes: json['NewStoreDiscountNotes']?.toString(),
      applyWarehouse: json['ApplyWarehouse'] as bool?,
      warehouseAllowance: _d(json['WarehouseAllowance']),
      warehouseGlaccount: json['WarehouseGlaccount']?.toString(),
      warehouseAllowanceNotes: json['WarehouseAllowanceNotes']?.toString(),
      applyAdvertising: json['ApplyAdvertising'] as bool?,
      advertisingDiscount: _d(json['AdvertisingDiscount']),
      advertisingGlaccount: json['AdvertisingGlaccount']?.toString(),
      advertisingDiscountNotes: json['AdvertisingDiscountNotes']?.toString(),
      applyManualAdvert: json['ApplyManualAdvert'] as bool?,
      manualAdvertising: _d(json['ManualAdvertising']),
      manualAdvertisingGlaccount: json['ManualAdvertisingGlaccount']?.toString(),
      manualAdvertisingNotes: json['ManualAdvertisingNotes']?.toString(),
      applyTrade: json['ApplyTrade'] as bool?,
      tradeDiscount: _d(json['TradeDiscount']),
      tradeDiscountGlaccount: json['TradeDiscountGlaccount']?.toString(),
      tradeDiscountNotes: json['TradeDiscountNotes']?.toString(),
      specialTerms: json['SpecialTerms']?.toString(),
      edipurchaseOrders: json['EdipurchaseOrders'] as bool?,
      ediinvoices: json['Ediinvoices'] as bool?,
      edipayments: json['Edipayments'] as bool?,
      ediorderStatus: json['EdiorderStatus'] as bool?,
      edishippingNotices: json['EdishippingNotices'] as bool?,
      approvedBy: json['ApprovedBy']?.toString(),
      customerRegionId: json['CustomerRegionId']?.toString(),
      customerSourceId: json['CustomerSourceId']?.toString(),
      customerIndustryId: json['CustomerIndustryId']?.toString(),
      confirmed: json['Confirmed'] as bool?,
      firstContacted: _dt(json['FirstContacted']),
      lastFollowUp: _dt(json['LastFollowUp']),
      nextFollowUp: _dt(json['NextFollowUp']),
      referedByExistingCustomer: json['ReferedByExistingCustomer'] as bool?,
      referedBy: json['ReferedBy']?.toString(),
      referedDate: _dt(json['ReferedDate']),
      referalUrl: json['ReferalUrl']?.toString(),
      hot: json['Hot'] as bool?,
      primaryInterest: json['PrimaryInterest']?.toString(),
      branchCode: json['BranchCode']?.toString(),
      knowYourCustomer: json['KnowYourCustomer'] as bool?,
      smsalert: json['Smsalert'] as bool?,
      emailAlert: json['EmailAlert'] as bool?,
      approved: json['Approved'] as bool?,
      approvedDate: _dt(json['ApprovedDate']),
      enteredBy: json['EnteredBy']?.toString(),
      convertedFromVendor: json['ConvertedFromVendor'] as bool?,
      convertedFromLead: json['ConvertedFromLead'] as bool?,
      lockedBy: json['LockedBy']?.toString(),
      lockTs: _dt(json['LockTs']),
      systemDate: _dt(json['SystemDate']),
      accountBalance: _d(json['AccountBalance']),
      customerFinancials: json['CustomerFinancials'] as Map<String, dynamic>?,
      customerComments: _list(json['CustomerComments']),
      customerShipToLocations: _list(json['CustomerShipToLocations']),
      customerShipForLocations: _list(json['CustomerShipForLocations']),
      customerCreditReferences: _list(json['CustomerCreditReferences']),
      workFlowTrail: _list(json['WorkFlowTrail']),
      raw: json,
    );
  }
}
