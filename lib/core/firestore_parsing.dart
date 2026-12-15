import 'package:cloud_firestore/cloud_firestore.dart';

/// Tolerant readers for legacy documents, where the same field may be a string
/// in one collection and a number in another (database-structure.md section 3.4).
int asInt(Object? v) {
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v.trim()) ?? double.tryParse(v.trim())?.toInt() ?? 0;
  return 0;
}

String asString(Object? v) => v == null ? '' : v.toString();

bool asBool(Object? v) {
  if (v is bool) return v;
  if (v is String) return v.toLowerCase() == 'true' || v == 'Y';
  return false;
}

DateTime? asDate(Object? v) {
  if (v is Timestamp) return v.toDate();
  if (v is DateTime) return v;
  if (v is String) return DateTime.tryParse(v);
  if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
  return null;
}

List<String> asStringList(Object? v) =>
    v is List ? v.map((e) => e.toString()).where((s) => s.isNotEmpty).toList() : const [];

/// First non-empty value among several possible legacy field names.
Object? firstOf(Map<String, dynamic> d, List<String> keys) {
  for (final k in keys) {
    final v = d[k];
    if (v != null && !(v is String && v.isEmpty)) return v;
  }
  return null;
}
