import 'dart:convert';

/// Validate a single Firestore document ID, never a path. Do not rewrite
/// identifiers on writes, since a different ID could target another record.
bool validDocumentId(String? id) =>
    id != null &&
    id.trim().isNotEmpty &&
    id != '.' &&
    id != '..' &&
    !id.contains('/') &&
    !(id.startsWith('__') && id.endsWith('__')) &&
    utf8.encode(id).length <= 1500;

String requireDocumentId(String? id) {
  if (!validDocumentId(id)) {
    throw ArgumentError('A valid document ID is required.');
  }
  return id!;
}
