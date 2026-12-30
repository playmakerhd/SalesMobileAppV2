import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../core/api_exception.dart';
import '../core/session.dart';
import '../services/lookup_service.dart';
import '../services/services.dart';
import '../services/shift_tracker.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'field_tracking_screen.dart';
import 'payment_confirmations_screen.dart';
import 'tax_financial_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _baseUrlCtrl;
  late final TextEditingController _tokenCtrl;
  late final TextEditingController _portalUserCtrl;
  late final TextEditingController _portalPassCtrl;
  late bool _useHttps;
  String _language = 'English';
  bool _saving = false;
  bool _savingPortalAccount = false;
  bool _obscurePortalPass = true;

  @override
  void initState() {
    super.initState();
    _baseUrlCtrl = TextEditingController(text: AppConfig.instance.baseUrl);
    _tokenCtrl = TextEditingController(text: AppConfig.instance.licenseToken);
    _useHttps = AppConfig.instance.useHttps;
    _portalUserCtrl = TextEditingController(text: AppConfig.instance.customerPortalServiceUsername ?? '');
    _portalPassCtrl = TextEditingController(text: AppConfig.instance.customerPortalServicePassword ?? '');
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadWarehouses());
  }

  @override
  void dispose() {
    _baseUrlCtrl.dispose();
    _tokenCtrl.dispose();
    _portalUserCtrl.dispose();
    _portalPassCtrl.dispose();
    super.dispose();
  }

  List<LookupOption>? _warehouses;
  bool _loadingWarehouses = false;
  String? _warehouseError;

  Future<void> _loadWarehouses() async {
    if (context.read<Session>().isCustomer) return;
    if (AppConfig.instance.customerPortalServiceUsername?.isNotEmpty != true) return;
    setState(() {
      _loadingWarehouses = true;
      _warehouseError = null;
    });
    try {
      final list = await context.read<Services>().customerAuth.serviceWarehouses();
      if (mounted) setState(() => _warehouses = list);
    } catch (e) {
      if (mounted) setState(() => _warehouseError = e is ApiException ? e.message : e.toString());
    } finally {
      if (mounted) setState(() => _loadingWarehouses = false);
    }
  }

  Future<void> _confirmSignOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You\'ll need your username and password to sign in again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(64, 40)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final navigator = Navigator.of(context);
    final session = context.read<Session>();
    await ShiftTracker.instance.signOut();
    await session.signOut();
    navigator.popUntil((route) => route.isFirst);
  }

  Future<void> _setDeliveryWarehouse(String? id) async {
    await AppConfig.instance.saveDeliveryWarehouse(id);
    if (!mounted) return;
    setState(() {});
    showApiSuccess(
      context,
      id == null ? 'Door delivery turned off for customers' : 'Door delivery orders will ship from $id',
    );
  }

  Widget _deliverySection(BuildContext context) {
    final current = AppConfig.instance.deliveryWarehouseId;
    final options = _warehouses ?? const <LookupOption>[];
    final value = options.any((w) => w.id == current) ? current : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Gap.lg),
        Text('Door delivery', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: Gap.xs),
        Text(
          'Customer orders for door delivery are fulfilled from this warehouse '
          '(company token ${AppConfig.instance.licenseToken}). Leave it unset to offer pickup only.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: Gap.sm),
        if (_loadingWarehouses)
          const LinearProgressIndicator()
        else if (_warehouses == null)
          OutlinedButton.icon(
            onPressed: _loadWarehouses,
            icon: const Icon(Icons.warehouse_outlined),
            label: const Text('Load warehouses'),
          )
        else
          DropdownButtonFormField<String?>(
            initialValue: value,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Delivery warehouse'),
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('Not offered — pickup only')),
              ...options.map(
                (w) => DropdownMenuItem<String?>(
                  value: w.id,
                  child: Text(w.display, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
            onChanged: _setDeliveryWarehouse,
          ),
        if (_warehouseError != null) ...[
          const SizedBox(height: Gap.sm),
          HintBanner(tone: HintTone.error, message: _warehouseError!),
        ],
      ],
    );
  }

  Future<void> _savePortalAccount() async {
    setState(() => _savingPortalAccount = true);
    await AppConfig.instance.saveCustomerPortalServiceAccount(
      username: _portalUserCtrl.text.trim(),
      password: _portalPassCtrl.text,
    );
    if (!mounted) return;
    setState(() => _savingPortalAccount = false);
    showApiSuccess(context, 'Customer portal service account saved');
    _loadWarehouses();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await AppConfig.instance.save(
      baseUrl: _baseUrlCtrl.text.trim(),
      licenseToken: _tokenCtrl.text.trim(),
      useHttps: _useHttps,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    showApiSuccess(context, 'Settings saved — applied app-wide');
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(Gap.md),
        children: [
          Text('Connection', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Gap.sm),
          TextField(
            controller: _baseUrlCtrl,
            decoration: const InputDecoration(
              labelText: 'API base URL',
              hintText: 'your-powerapi-host.example.com/PowerAPI',
            ),
            keyboardType: TextInputType.url,
          ),
          const SizedBox(height: Gap.md),
          TextField(
            controller: _tokenCtrl,
            decoration: const InputDecoration(labelText: 'License / tenant token'),
          ),
          const SizedBox(height: Gap.md),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('HTTPS'),
            value: _useHttps,
            onChanged: (v) => setState(() => _useHttps = v),
          ),
          const SizedBox(height: Gap.lg),
          Text('Language', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Gap.sm),
          DropdownButtonFormField<String>(
            initialValue: _language,
            items: const [
              DropdownMenuItem(value: 'English', child: Text('English')),
              DropdownMenuItem(value: 'French', child: Text('French')),
              DropdownMenuItem(value: 'Spanish', child: Text('Spanish')),
            ],
            onChanged: (v) => setState(() => _language = v ?? _language),
          ),
          const SizedBox(height: Gap.xl),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Save'),
          ),
          if (!context.watch<Session>().isCustomer) ...[
            const SizedBox(height: Gap.xl),
            Text('Customer Portal', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: Gap.sm),
            Text(
              'The customer login screen authenticates behind the scenes with this '
              'internal service account before verifying the customer\'s own '
              'credentials — a stand-in until the backend has its own customer '
              'auth path.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: Gap.md),
            TextField(
              controller: _portalUserCtrl,
              decoration: const InputDecoration(labelText: 'Service account username'),
            ),
            const SizedBox(height: Gap.md),
            TextField(
              controller: _portalPassCtrl,
              obscureText: _obscurePortalPass,
              decoration: InputDecoration(
                labelText: 'Service account password',
                suffixIcon: IconButton(
                  icon: Icon(_obscurePortalPass ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                  onPressed: () => setState(() => _obscurePortalPass = !_obscurePortalPass),
                ),
              ),
            ),
            const SizedBox(height: Gap.md),
            FilledButton(
              onPressed: _savingPortalAccount ? null : _savePortalAccount,
              child: _savingPortalAccount
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save Portal Account'),
            ),
            _deliverySection(context),
            const SizedBox(height: Gap.xl),
            Text('Setup', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: Gap.sm),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.percent),
              title: const Text('Tax groups'),
              subtitle: const Text('Tax groups and their rates'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TaxFinancialScreen()),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.account_balance_outlined),
              title: const Text('Bank transfers'),
              subtitle: const Text('Confirm customer transfers and see past ones'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PaymentConfirmationsScreen()),
              ),
            ),
            if (context.watch<ShiftTracker>().canSupervise)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.map_outlined),
                title: const Text('Field tracking'),
                subtitle: const Text('Live reps, routes and customer visits'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const FieldTrackingScreen()),
                ),
              ),
          ],
          if (context.watch<Session>().isLoggedIn) ...[
            const SizedBox(height: Gap.xl),
            const Divider(),
            const SizedBox(height: Gap.md),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
                side: BorderSide(color: Theme.of(context).colorScheme.error),
              ),
              icon: const Icon(Icons.logout),
              label: const Text('Sign out'),
              onPressed: _confirmSignOut,
            ),
          ],
        ],
      ),
    );
  }
}
