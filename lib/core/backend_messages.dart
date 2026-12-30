String? explainBackendMessage(String raw) {
  final m = raw.toLowerCase();
  if (m.contains('backorder')) {
    return 'There isn\'t enough free stock in the selected warehouse, so the order '
        'was put on back order. You can still pick it, but invoicing will be '
        'refused until stock is received — or choose another warehouse on a new order.';
  }
  if (m.contains('insufficent stock') || m.contains('insufficient stock')) {
    return 'The inventory ledger shows too little stock in this warehouse to invoice. '
        'Ask the store team to receive or transfer stock, then try Invoice again.';
  }
  if (m.contains('cancel date is older')) {
    return 'The order\'s cancel date has passed, so it can no longer be booked. '
        'Create a new order.';
  }
  if (m.contains('undefined total') || m.contains('no detail items')) {
    return 'The document has no priced lines. Add items with a price and save again.';
  }
  if (m.contains('approvedby field is empty')) {
    return 'Choose who approves this quotation (Doc.Details tab) before booking it.';
  }
  if (m.contains('authority to approve') || m.contains('permission to approve')) {
    return 'Only the approver chosen on this quotation can approve it. Ask them to '
        'approve it, then tap "Check status".';
  }
  if (m.contains('booked and approved before conversion')) {
    return 'A quotation must be booked and approved before it can become an order.';
  }
  if (m.contains("amount '0' cannot be less than or equal zero")) {
    return 'The server rejected this payment because of a known backend issue: it '
        'insists on a write-off amount on every receipt line. Ask finance to receipt '
        'this invoice in the back office until the backend is fixed.';
  }
  if (m.contains('bankid') && m.contains('empty')) {
    return 'A deposit bank account is required, but the server returned no bank '
        'accounts to choose from. Ask finance to receipt this invoice in the back office.';
  }
  if (m.contains('moved to on hold')) {
    return "The customer's balance and credit limit don't cover this order, so it is on hold. "
        'Take payment from the customer, then tap Release hold.';
  }
  if (m.contains('release on hold order')) {
    return "The order is still not covered by the customer's balance and credit limit. Record or "
        "confirm the customer's payment first, then try Release hold again.";
  }
  if (m.contains('already invoiced')) {
    return 'This order has already been invoiced.';
  }
  return null;
}
