import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/customer.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class NewCustomerScreen extends StatefulWidget {
  const NewCustomerScreen({super.key});

  @override
  State<NewCustomerScreen> createState() => _NewCustomerScreenState();
}

class _NewCustomerScreenState extends State<NewCustomerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _idCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _address1Ctrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  bool _saving = false;
  List<String> _classes = const [];
  String? _class;
  bool _loadingClasses = true;

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    try {
      final classes = await context.read<Services>().customers.customerClasses();
      if (!mounted) return;
      setState(() {
        _classes = classes;
        _class = classes.contains('Individual') ? 'Individual' : (classes.isEmpty ? null : classes.first);
      });
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _loadingClasses = false);
    }
  }

  @override
  void dispose() {
    _idCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _address1Ctrl.dispose();
    _cityCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final dto = {
        'CustomerId': _idCtrl.text.trim().toUpperCase(),
        'CustomerName': _nameCtrl.text.trim(),
        'CustomerClass': _class,
        'AccountStatus': 'Open',
        'TermsId': 'Net Due',
        'TaxGroupId': 'DEFAULT',
        'CustomerPhone': _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
        'CustomerEmail': _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
        'CustomerAddress1': _address1Ctrl.text.trim().isEmpty ? null : _address1Ctrl.text.trim(),
        'CustomerCity': _cityCtrl.text.trim().isEmpty ? null : _cityCtrl.text.trim(),
        'IdempotencyKey': DateTime.now().microsecondsSinceEpoch.toString(),
      };
      await context.read<Services>().customers.create(dto);
      if (!mounted) return;
      final customer = Customer.fromJson(dto);
      showApiSuccess(context, 'Customer created');
      Navigator.of(context).pop(customer);
    } catch (e) {
      if (mounted) showApiError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Customer')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(Gap.md),
          children: [
            TextFormField(
              controller: _idCtrl,
              decoration: const InputDecoration(
                labelText: 'Customer ID *',
                helperText: 'Letters, digits and spaces only. The customer signs in with this.',
              ),
              textCapitalization: TextCapitalization.characters,
              validator: (v) {
                final value = v?.trim() ?? '';
                if (value.isEmpty) return 'Required';
                if (!RegExp(r'^[A-Za-z0-9 ]+$').hasMatch(value)) return 'Use letters, digits or spaces only';
                return null;
              },
            ),
            const SizedBox(height: Gap.md),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Name *'),
              textCapitalization: TextCapitalization.words,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: Gap.md),
            DropdownButtonFormField<String>(
              key: ValueKey(_class),
              initialValue: _class,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Customer class *',
                helperText: _loadingClasses
                    ? 'Loading classes...'
                    : (_classes.isEmpty ? 'No customer classes returned by the server' : null),
              ),
              items: [for (final c in _classes) DropdownMenuItem(value: c, child: Text(c))],
              onChanged: (v) => setState(() => _class = v),
              validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: Gap.md),
            TextFormField(
              controller: _phoneCtrl,
              decoration: const InputDecoration(labelText: 'Phone'),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: Gap.md),
            TextFormField(
              controller: _emailCtrl,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: Gap.md),
            TextFormField(
              controller: _address1Ctrl,
              decoration: const InputDecoration(labelText: 'Address'),
            ),
            const SizedBox(height: Gap.md),
            TextFormField(
              controller: _cityCtrl,
              decoration: const InputDecoration(labelText: 'City'),
            ),
            const SizedBox(height: Gap.lg),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Create Customer'),
            ),
          ],
        ),
      ),
    );
  }
}
