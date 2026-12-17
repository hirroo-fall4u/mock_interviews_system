import 'package:cloud_firestore/cloud_firestore.dart';

/// Parses a Firestore [Timestamp], [DateTime], or ISO-8601 string into [DateTime].
DateTime parseTimestamp(dynamic value, {DateTime? fallback}) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return parsed;
  }
  if (fallback != null) return fallback;
  throw FormatException('Expected a valid timestamp value, got: $value');
}

/// Parses an optional Firestore timestamp value into a nullable [DateTime].
DateTime? parseNullableTimestamp(dynamic value) {
  if (value == null) return null;
  return parseTimestamp(value);
}
