import 'package:intl/intl.dart';

/// Date and initials formatting helpers.
abstract final class AppFormatters {
  static final DateFormat _shortDate = DateFormat('MMM dd');
  static final DateFormat _fullDate = DateFormat('MMM dd, yyyy • hh:mm a');

  static String shortDate(DateTime date) => _shortDate.format(date.toLocal());

  static String fullDate(DateTime date) => _fullDate.format(date.toLocal());

  static String initialsFromName(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  static String firstName(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? 'Candidate' : parts.first;
  }
}
