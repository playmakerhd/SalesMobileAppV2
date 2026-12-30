import 'package:flutter/foundation.dart';

class CustomerRefresh extends ChangeNotifier {
  CustomerRefresh._();
  static final CustomerRefresh instance = CustomerRefresh._();

  void changed() => notifyListeners();
}
