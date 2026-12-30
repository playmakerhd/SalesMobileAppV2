import 'package:intl/intl.dart';

final _amount = NumberFormat('#,##0.00', 'en_US');

String naira(num? value) {
  final v = (value ?? 0).toDouble();
  final text = '₦${_amount.format(v.abs())}';
  return v < 0 ? '-$text' : text;
}
