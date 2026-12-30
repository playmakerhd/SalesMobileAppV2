import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config/app_config.dart';
import 'core/api_client.dart';
import 'core/reauth.dart';
import 'core/session.dart';
import 'screens/customer/customer_home_shell.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'services/services.dart';
import 'services/shift_tracker.dart';
import 'theme/app_theme.dart';
import 'widgets/common.dart';

Future<void> main() async {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      debugPrint('=== FlutterError ===');
      debugPrint(details.exceptionAsString());
      debugPrint(details.stack.toString());
    };
    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      debugPrint('=== Uncaught error ===');
      debugPrint(error.toString());
      debugPrint(stack.toString());
      return true;
    };

    if (kDebugMode) {
      HttpOverrides.global = _DevCertHttpOverrides();
    }

    await AppConfig.instance.load();
    runApp(const SalesApp());
  }, (error, stack) {
    debugPrint('=== Uncaught zone error ===');
    debugPrint(error.toString());
    debugPrint(stack.toString());
  });
}

class SalesApp extends StatelessWidget {
  const SalesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppConfig>.value(value: AppConfig.instance),
        ChangeNotifierProvider<ShiftTracker>.value(value: ShiftTracker.instance),
      ],
      child: ChangeNotifierProvider<Session>(
        create: (_) => Session(),
        child: Builder(builder: (context) {
          return ProxyProvider<Session, ApiClient>(
            update: (_, session, _) => ApiClient(session),
            child: ProxyProvider<ApiClient, Services>(
              update: (_, client, _) => Services(client),
              child: MaterialApp(
                navigatorKey: Reauth.instance.navigatorKey,
                title: 'Power Sales Hub',
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light(),
                home: const _RootRouter(),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _RootRouter extends StatefulWidget {
  const _RootRouter();

  @override
  State<_RootRouter> createState() => _RootRouterState();
}

class _RootRouterState extends State<_RootRouter> {
  bool _restoring = true;

  @override
  void initState() {
    super.initState();
    context.read<Session>().restore().whenComplete(() {
      if (mounted) setState(() => _restoring = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_restoring) return const Scaffold(body: LoadingView());
    final session = context.watch<Session>();
    if (!session.isLoggedIn) return const LoginScreen();
    return session.isCustomer ? const CustomerHomeShell() : const HomeShell();
  }
}

class _DevCertHttpOverrides extends HttpOverrides {
  static const _devHosts = {'10.0.2.2', 'localhost', '127.0.0.1'};

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (cert, host, port) => _devHosts.contains(host);
  }
}
