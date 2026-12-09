import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Date in the active locale ("Dec 1, 2026" / "1 Ara 2026").
String sellerDate(BuildContext context, DateTime date) {
  final locale = Localizations.maybeLocaleOf(context)?.toString() ?? 'en';
  return DateFormat.yMMMd(locale).format(date);
}

/// "customer · date" with whichever parts exist; null when neither does.
String? sellerMetaLine(
  BuildContext context, {
  String? customer,
  DateTime? date,
}) {
  final parts = [
    if (customer != null && customer.trim().isNotEmpty) customer.trim(),
    if (date != null) sellerDate(context, date),
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}
