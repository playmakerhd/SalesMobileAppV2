import 'package:flutter/material.dart';
import '../widgets/reauth_sheet.dart';
import 'session.dart';

class Reauth {
  Reauth._();
  static final Reauth instance = Reauth._();

  final navigatorKey = GlobalKey<NavigatorState>();
  Future<bool>? _inFlight;

  Future<bool> request(Session session) {
    if (session.isCustomer || !session.isLoggedIn) return Future.value(false);
    return _inFlight ??= _show(session).whenComplete(() => _inFlight = null);
  }

  Future<bool> _show(Session session) async {
    final context = navigatorKey.currentContext;
    if (context == null) return false;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      useSafeArea: true,
      builder: (_) => ReauthSheet(session: session),
    );
    return ok == true;
  }
}
