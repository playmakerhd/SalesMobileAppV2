import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/services.dart';
import '../services/shift_tracker.dart';
import '../widgets/shift_bar.dart';
import '../widgets/common.dart';
import 'customer_entry_screen.dart';
import 'invoice_list_screen.dart';
import 'new_sales_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final tracker = ShiftTracker.instance..attach(context.read<Services>().tracking);
      tracker.refresh();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ShiftTracker.instance
        ..attach(context.read<Services>().tracking)
        ..refresh();
    }
  }

  void _onTap(int index) {
    if (index == 2) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NewSalesScreen()));
      return;
    }
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const InvoiceListScreen(),
      const CustomerEntryScreen(),
      const SizedBox.shrink(),
      const ReportsScreen(),
      const SettingsScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ShiftBar(),
          AppBottomNav(currentIndex: _index, onTap: _onTap),
        ],
      ),
    );
  }
}
