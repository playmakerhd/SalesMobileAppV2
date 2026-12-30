import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../core/contact_actions.dart';
import '../core/money.dart';
import '../models/customer.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/customer_visit_card.dart';
import 'new_sales_screen.dart';

class CustomerDetailScreen extends StatefulWidget {
  final Customer customer;

  const CustomerDetailScreen({super.key, required this.customer});

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  late Customer _customer;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _customer = widget.customer;
    _refreshDetails();
  }

  Future<void> _refreshDetails() async {
    if (_customer.customerId == null) return;
    setState(() {
      _loading = true;
    });
    try {
      final updated = await context.read<Services>().customers.getById(_customer.customerId!);
      if (updated != null && mounted) {
        setState(() {
          _customer = updated;
        });
      }
    } catch (e) {
      debugPrint('Failed to refresh customer details: $e');
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'N/A';
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final currencySymbol = context.watch<AppConfig>().currencySymbol;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshDetails,
            tooltip: 'Refresh details',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshDetails,
        child: ListView(
          padding: const EdgeInsets.all(Gap.md),
          children: [
            _buildHeaderCard(scheme, theme),
            const SizedBox(height: Gap.md),
            if (_loading) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: Gap.md),
            ],
            _buildQuickActions(context, scheme, theme),
            const SizedBox(height: Gap.md),
            if (_customer.customerId != null) ...[
              CustomerVisitCard(
                key: ValueKey(_customer.customerId),
                customerId: _customer.customerId!,
                addresses: [
                  const CustomerAddressOption(shipToId: '', label: 'Main address'),
                  for (final loc in (_customer.customerShipToLocations ?? const []).whereType<Map>())
                    if ((loc['ShipToId'] ?? '').toString().isNotEmpty)
                      CustomerAddressOption(
                        shipToId: loc['ShipToId'].toString(),
                        label: (loc['ShipToName'] ?? loc['ShipToId']).toString(),
                      ),
                ],
              ),
              const SizedBox(height: Gap.md),
            ],
            _buildFinancialSection(scheme, theme, currencySymbol),
            const SizedBox(height: Gap.md),
            _buildContactSection(scheme, theme),
            const SizedBox(height: Gap.md),
            _buildAddressSection(scheme, theme),
            const SizedBox(height: Gap.md),
            _buildMetadataSection(scheme, theme),
            const SizedBox(height: Gap.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(ColorScheme scheme, ThemeData theme) {
    final initial = (_customer.name?.isNotEmpty ?? false) ? _customer.name![0].toUpperCase() : '?';
    final status = _customer.accountStatus ?? 'Active';
    final isLocked = _customer.lockedBy != null;

    return ModernCard(
      padding: EdgeInsets.zero,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              scheme.primary,
              scheme.primary.withValues(alpha: 0.85),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: scheme.onPrimary,
                  foregroundColor: scheme.primary,
                  radius: 30,
                  child: Text(
                    initial,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 24),
                  ),
                ),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _customer.name ?? 'Unknown Customer',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: scheme.onPrimary,
                        ),
                      ),
                      const SizedBox(height: Gap.xs),
                      Text(
                        'ID: ${_customer.customerId ?? "N/A"}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onPrimary.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(color: Colors.white24, height: Gap.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildHeaderBadge(
                  label: status,
                  icon: Icons.check_circle_outline,
                  bgColor: Colors.white24,
                  textColor: scheme.onPrimary,
                ),
                if (isLocked)
                  _buildHeaderBadge(
                    label: 'Locked',
                    icon: Icons.lock_outline,
                    bgColor: scheme.errorContainer,
                    textColor: scheme.onErrorContainer,
                  ),
                if (_customer.customerSince != null)
                  _buildHeaderBadge(
                    label: 'Since ${_customer.customerSince!.year}',
                    icon: Icons.calendar_today_outlined,
                    bgColor: Colors.white12,
                    textColor: scheme.onPrimary,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderBadge({
    required String label,
    required IconData icon,
    required Color bgColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  String? get _phone => (_customer.telephone?.trim().isEmpty ?? true) ? null : _customer.telephone!.trim();
  String? get _email => (_customer.customerEmail?.trim().isEmpty ?? true) ? null : _customer.customerEmail!.trim();

  Widget _contactButton(IconData icon, String label, VoidCallback onPressed) => Expanded(
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), padding: const EdgeInsets.symmetric(horizontal: 8)),
          onPressed: () {
            HapticFeedback.lightImpact();
            onPressed();
          },
          icon: Icon(icon, size: 18),
          label: Text(label, overflow: TextOverflow.ellipsis),
        ),
      );

  Widget _buildQuickActions(BuildContext context, ColorScheme scheme, ThemeData theme) {
    final phone = _phone;
    final email = _email;
    final greeting = 'Hello ${_customer.name ?? ''},'.replaceAll(' ,', ',');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () {
            HapticFeedback.lightImpact();
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => NewSalesScreen(initialCustomer: _customer)),
            );
          },
          icon: const Icon(Icons.add_shopping_cart, size: 18),
          label: const Text('New Order'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        ),
        if (phone != null || email != null) ...[
          const SizedBox(height: Gap.sm),
          Row(
            children: [
              if (phone != null) _contactButton(Icons.call_outlined, 'Call', () => ContactActions.call(context, phone)),
              if (phone != null) const SizedBox(width: Gap.sm),
              if (phone != null)
                _contactButton(Icons.chat_outlined, 'WhatsApp',
                    () => ContactActions.whatsapp(context, phone, message: greeting)),
              if (phone != null && email != null) const SizedBox(width: Gap.sm),
              if (email != null) _contactButton(Icons.mail_outline, 'Email', () => ContactActions.email(context, email)),
            ],
          ),
        ] else ...[
          const SizedBox(height: Gap.sm),
          const HintBanner(message: 'No phone number or email on file — add them in the back office to contact this customer from here.'),
        ],
      ],
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
    required ColorScheme scheme,
    required ThemeData theme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: Gap.xs, bottom: Gap.sm),
          child: Row(
            children: [
              Icon(icon, size: 20, color: scheme.primary),
              const SizedBox(width: Gap.sm),
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
        ),
        ModernCard(
          padding: const EdgeInsets.all(Gap.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow({
    required String label,
    required String? value,
    required ColorScheme scheme,
    required ThemeData theme,
    IconData? icon,
    VoidCallback? onTap,
  }) {
    final hasValue = value != null && value.trim().isNotEmpty;
    final displayValue = hasValue ? value : 'N/A';

    Widget content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: scheme.outline),
          const SizedBox(width: Gap.sm),
        ],
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.outline,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(
            displayValue,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: hasValue ? FontWeight.bold : FontWeight.normal,
              color: hasValue ? scheme.onSurface : scheme.outline,
            ),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );

    if (onTap != null && hasValue) {
      content = InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              Expanded(child: content),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right, size: 18, color: scheme.primary),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: content,
    );
  }

  Widget _buildFinancialSection(ColorScheme scheme, ThemeData theme, String currencySymbol) {
    final balance = _customer.accountBalance ?? 0.0;
    final creditLimit = _customer.creditLimit ?? 0.0;
    final creditRating = _customer.creditRating ?? 'N/A';

    return _buildSection(
      title: 'Financial Profile',
      icon: Icons.account_balance_wallet_outlined,
      scheme: scheme,
      theme: theme,
      children: [
        _buildDetailRow(
          label: 'Account Balance',
          value: naira(balance),
          scheme: scheme,
          theme: theme,
          icon: Icons.monetization_on_outlined,
        ),
        const Divider(height: 12),
        _buildDetailRow(
          label: 'Credit Limit',
          value: naira(creditLimit),
          scheme: scheme,
          theme: theme,
          icon: Icons.credit_card_outlined,
        ),
        const Divider(height: 12),
        _buildDetailRow(
          label: 'Credit Rating',
          value: creditRating,
          scheme: scheme,
          theme: theme,
          icon: Icons.star_border_outlined,
        ),
        const Divider(height: 12),
        _buildDetailRow(
          label: 'Terms Code',
          value: _customer.termsId,
          scheme: scheme,
          theme: theme,
          icon: Icons.gavel_outlined,
        ),
        if (_customer.currencyId != null) ...[
          const Divider(height: 12),
          _buildDetailRow(
            label: 'Currency',
            value: _customer.currencyId,
            scheme: scheme,
            theme: theme,
            icon: Icons.currency_exchange_outlined,
          ),
        ],
      ],
    );
  }

  Widget _buildContactSection(ColorScheme scheme, ThemeData theme) {
    return _buildSection(
      title: 'Contact Information',
      icon: Icons.contact_mail_outlined,
      scheme: scheme,
      theme: theme,
      children: [
        _buildDetailRow(
          label: 'Main Phone',
          value: _customer.telephone,
          scheme: scheme,
          theme: theme,
          icon: Icons.phone,
          onTap: _phone != null ? () => ContactActions.call(context, _phone!) : null,
        ),
        if (_phone != null) ...[
          const Divider(height: 12),
          _buildDetailRow(
            label: 'WhatsApp',
            value: 'Start a chat',
            scheme: scheme,
            theme: theme,
            icon: Icons.chat_outlined,
            onTap: () => ContactActions.whatsapp(context, _phone!, message: 'Hello ${_customer.name ?? ''},'),
          ),
        ],
        const Divider(height: 12),
        _buildDetailRow(
          label: 'Email Address',
          value: _customer.customerEmail,
          scheme: scheme,
          theme: theme,
          icon: Icons.email,
          onTap: _email != null ? () => ContactActions.email(context, _email!) : null,
        ),
        const Divider(height: 12),
        _buildDetailRow(
          label: 'Contact Person',
          value: _customer.attention,
          scheme: scheme,
          theme: theme,
          icon: Icons.person_outline,
        ),
        if (_customer.customerFirstName != null || _customer.customerLastName != null) ...[
          const Divider(height: 12),
          _buildDetailRow(
            label: 'Full Name',
            value: '${_customer.customerSalutation ?? ""} ${_customer.customerFirstName ?? ""} ${_customer.customerLastName ?? ""}'.trim(),
            scheme: scheme,
            theme: theme,
            icon: Icons.person_pin_outlined,
          ),
        ],
        if (_customer.customerFax != null && _customer.customerFax!.isNotEmpty) ...[
          const Divider(height: 12),
          _buildDetailRow(
            label: 'Fax Number',
            value: _customer.customerFax,
            scheme: scheme,
            theme: theme,
            icon: Icons.print_outlined,
          ),
        ],
        if (_customer.customerWebPage != null && _customer.customerWebPage!.isNotEmpty) ...[
          const Divider(height: 12),
          _buildDetailRow(
            label: 'Website',
            value: _customer.customerWebPage,
            scheme: scheme,
            theme: theme,
            icon: Icons.language_outlined,
            onTap: () => ContactActions.website(context, _customer.customerWebPage!),
          ),
        ],
      ],
    );
  }

  Widget _buildAddressSection(ColorScheme scheme, ThemeData theme) {
    final billingAddress = [
      _customer.customerAddress1,
      _customer.customerAddress2,
      _customer.customerAddress3,
      [
        _customer.customerCity,
        _customer.customerState,
        _customer.customerZip,
      ].where((e) => e != null && e.trim().isNotEmpty).join(', '),
      _customer.customerCountry,
    ].where((e) => e != null && e.trim().isNotEmpty).join('\n');

    return _buildSection(
      title: 'Address & Shipping',
      icon: Icons.location_on_outlined,
      scheme: scheme,
      theme: theme,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.home_outlined, size: 16, color: scheme.outline),
            const SizedBox(width: Gap.sm),
            Text(
              'Billing Address',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.outline,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: Gap.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(Gap.md),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
          ),
          child: SelectableText(
            billingAddress.trim().isNotEmpty ? billingAddress : 'No address specified',
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.4,
            ),
          ),
        ),
        if (_customer.customerShipToLocations != null && _customer.customerShipToLocations!.isNotEmpty) ...[
          const Divider(height: 24),
          Row(
            children: [
              Icon(Icons.local_shipping_outlined, size: 16, color: scheme.outline),
              const SizedBox(width: Gap.sm),
              Text(
                'Ship-To Locations (${_customer.customerShipToLocations!.length})',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.outline,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.sm),
          ..._customer.customerShipToLocations!.map((loc) {
            final locName = loc['ShipToName'] ?? loc['ShipToId'] ?? 'Location';
            final locAddr = [
              loc['ShipToAddress1'],
              loc['ShipToAddress2'],
              loc['ShipToCity']
            ].where((e) => e != null && e.toString().trim().isNotEmpty).join(', ');
            return Card(
              margin: const EdgeInsets.only(bottom: Gap.sm),
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.15),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              child: ListTile(
                dense: true,
                title: Text(locName.toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(locAddr.isNotEmpty ? locAddr : 'No detail address'),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildMetadataSection(ColorScheme scheme, ThemeData theme) {
    return _buildSection(
      title: 'Additional Information',
      icon: Icons.info_outline,
      scheme: scheme,
      theme: theme,
      children: [
        _buildDetailRow(
          label: 'Customer Class',
          value: _customer.customerClass,
          scheme: scheme,
          theme: theme,
          icon: Icons.category_outlined,
        ),
        const Divider(height: 12),
        _buildDetailRow(
          label: 'Customer Since',
          value: _formatDate(_customer.customerSince),
          scheme: scheme,
          theme: theme,
          icon: Icons.calendar_today_outlined,
        ),
        if (_customer.customerSpecialInstructions != null && _customer.customerSpecialInstructions!.isNotEmpty) ...[
          const Divider(height: 24),
          Row(
            children: [
              Icon(Icons.note_alt_outlined, size: 16, color: scheme.outline),
              const SizedBox(width: Gap.sm),
              Text(
                'Special Instructions',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.outline,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(Gap.md),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _customer.customerSpecialInstructions!,
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.4,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
