import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/json_keys.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class TaxFinancialScreen extends StatefulWidget {
  const TaxFinancialScreen({super.key});

  @override
  State<TaxFinancialScreen> createState() => _TaxFinancialScreenState();
}

class _TaxFinancialScreenState extends State<TaxFinancialScreen> {
  List<dynamic> _groups = [];
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final groups = await context.read<Services>().tax.getTaxGroups();
      if (mounted) setState(() => _groups = groups);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tax groups')),
      body: _loading
          ? ListView.builder(itemCount: 5, itemBuilder: (_, _) => const SkeletonListTile())
          : _error != null
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('Could not load tax groups'),
                    const SizedBox(height: Gap.sm),
                    OutlinedButton(onPressed: _load, child: const Text('Retry')),
                  ]),
                )
              : _groups.isEmpty
                  ? const EmptyState(icon: Icons.percent, message: 'No tax groups configured')
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        itemCount: _groups.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final g = _groups[index] as Map<String, dynamic>;
                          final percent = jsonValue(g, 'TotalPercent');
                          final rate = percent is num ? percent : num.tryParse('${percent ?? ''}');
                          return ListTile(
                            leading: const Icon(Icons.percent),
                            title: Text((jsonValue(g, 'TaxGroupId') ?? '').toString()),
                            subtitle: jsonValue(g, 'TaxOnTax') == true ? const Text('Tax on tax') : null,
                            trailing: rate == null ? null : Text('${rate.toStringAsFixed(rate % 1 == 0 ? 0 : 2)}%'),
                          );
                        },
                      ),
                    ),
    );
  }
}
