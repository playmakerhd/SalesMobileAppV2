import '../core/json_keys.dart';

String? _str(Map<String, dynamic> json, String key) {
  final v = jsonValue(json, key)?.toString();
  return (v == null || v.isEmpty) ? null : v;
}

double? _num(Map<String, dynamic> json, String key) {
  final v = jsonValue(json, key);
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

DateTime? _date(Map<String, dynamic> json, String key) {
  final v = _str(json, key);
  return v == null ? null : DateTime.tryParse(v);
}

class CustomerPaymentAccount {
  const CustomerPaymentAccount({
    required this.bankId,
    required this.bankName,
    required this.accountNumber,
    this.accountName,
  });

  final String bankId;
  final String bankName;
  final String accountNumber;
  final String? accountName;

  factory CustomerPaymentAccount.fromJson(Map<String, dynamic> json) => CustomerPaymentAccount(
        bankId: _str(json, 'BankId') ?? '',
        bankName: _str(json, 'BankName') ?? _str(json, 'BankId') ?? 'Bank',
        accountNumber: _str(json, 'AccountNumber') ?? '',
        accountName: _str(json, 'AccountName'),
      );
}

enum BankTransferStatus { pending, confirmed, rejected }

class BankTransfer {
  const BankTransfer({
    required this.transferId,
    required this.customerId,
    required this.orderNumber,
    required this.amount,
    this.reference,
    required this.status,
    this.customerName,
    this.orderTotal,
    this.bankName,
    this.accountNumber,
    this.rejectionReason,
    this.receiptId,
    this.proofFileName,
    this.proofContentType,
    this.submittedDate,
    this.reviewedBy,
    this.rowVersion,
  });

  final String transferId;
  final String customerId;
  final String? customerName;
  final String orderNumber;
  final double? orderTotal;
  final double amount;
  final String? reference;
  final BankTransferStatus status;
  final String? bankName;
  final String? accountNumber;
  final String? rejectionReason;
  final String? receiptId;
  final String? proofFileName;
  final String? proofContentType;
  final DateTime? submittedDate;
  final String? reviewedBy;
  final String? rowVersion;

  bool get amountMatchesOrder => orderTotal == null || (orderTotal! - amount).abs() < 0.005;

  bool get proofIsPdf => (proofContentType ?? '').contains('pdf');

  factory BankTransfer.fromJson(Map<String, dynamic> json) => BankTransfer(
        transferId: _str(json, 'TransferId') ?? '',
        customerId: _str(json, 'CustomerId') ?? '',
        customerName: _str(json, 'CustomerName'),
        orderNumber: _str(json, 'OrderNumber') ?? '',
        orderTotal: _num(json, 'OrderTotal'),
        amount: _num(json, 'Amount') ?? 0,
        reference: _str(json, 'Reference'),
        status: switch (_str(json, 'Status')?.toLowerCase()) {
          'confirmed' => BankTransferStatus.confirmed,
          'rejected' => BankTransferStatus.rejected,
          _ => BankTransferStatus.pending,
        },
        bankName: _str(json, 'BankName'),
        accountNumber: _str(json, 'AccountNumber'),
        rejectionReason: _str(json, 'RejectionReason'),
        receiptId: _str(json, 'ReceiptId'),
        proofFileName: _str(json, 'ProofFileName'),
        proofContentType: _str(json, 'ProofContentType'),
        submittedDate: _date(json, 'SubmittedDate'),
        reviewedBy: _str(json, 'ReviewedBy'),
        rowVersion: _str(json, 'RowVersion'),
      );
}
