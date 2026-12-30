import '../core/api_client.dart';
import 'auth_service.dart';
import 'bank_transfer_service.dart';
import 'customer_auth_service.dart';
import 'customer_service.dart';
import 'document_service.dart';
import 'field_tracking_service.dart';
import 'invoice_service.dart';
import 'item_service.dart';
import 'lookup_service.dart';
import 'order_service.dart';
import 'payment_gateway_service.dart';
import 'receipt_service.dart';
import 'report_service.dart';
import 'sales_workflow_service.dart';
import 'statement_service.dart';
import 'tax_service.dart';

class Services {
  Services(ApiClient client)
      : auth = AuthService(client),
        customerAuth = CustomerAuthService(client),
        customers = CustomerService(client),
        items = ItemService(client),
        orders = OrderService(client),
        invoices = InvoiceService(client),
        receipts = ReceiptService(client),
        reports = ReportService(client),
        documents = DocumentService(client),
        tax = TaxService(client),
        statements = StatementService(client),
        paymentGateway = PaymentGatewayService(client),
        bankTransfers = BankTransferService(client),
        lookups = LookupService(client),
        workflow = SalesWorkflowService(client),
        tracking = FieldTrackingService(client);

  final AuthService auth;
  final CustomerAuthService customerAuth;
  final CustomerService customers;
  final ItemService items;
  final OrderService orders;
  final InvoiceService invoices;
  final ReceiptService receipts;
  final ReportService reports;
  final DocumentService documents;
  final TaxService tax;
  final StatementService statements;
  final PaymentGatewayService paymentGateway;
  final BankTransferService bankTransfers;
  final LookupService lookups;
  final SalesWorkflowService workflow;
  final FieldTrackingService tracking;
}
