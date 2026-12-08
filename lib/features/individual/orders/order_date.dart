import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Order date in the active locale (e.g. "Jan 2, 2025" / "2 Oca 2025").
/// Falls back to the raw backend string when it cannot be parsed.
String formatOrderDate(BuildContext context, String raw) {
  final dt = DateTime.tryParse(raw);
  if (dt == null) return raw;
  final locale = Localizations.maybeLocaleOf(context)?.toString() ?? 'en';
  return DateFormat.yMMMd(locale).format(dt);
}
