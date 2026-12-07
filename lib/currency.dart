import 'package:intl/intl.dart';

final rmFmt = NumberFormat.currency(locale: 'en_MY', symbol: 'RM', decimalDigits: 2);

String rm(num v) {
  if (v == v.roundToDouble()) return 'RM${v.toStringAsFixed(0)}';
  return rmFmt.format(v);
}
