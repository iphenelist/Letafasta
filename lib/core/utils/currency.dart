import 'package:intl/intl.dart';

final _fmt = NumberFormat('#,##0', 'en_US');

String formatTzs(num amount) => 'TZS ${_fmt.format(amount)}';
