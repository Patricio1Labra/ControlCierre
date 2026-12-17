import 'package:intl/intl.dart';

final NumberFormat _currencyFormatter = NumberFormat('#,##0', 'es_CL');

String formatCurrency(double value) => '\$${_currencyFormatter.format(value)}';
