import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'db.dart';

/// A local-only account has no server to restore from. This is a plain JSON
/// snapshot of the replica plus attachment bytes, created only when the person
/// asks for it and never uploaded by Odot.
class LocalBackup {
  const LocalBackup();

  static const maxBytes = 64 * 1024 * 1024;

  Future<File> create(OdotDb db) async {
    final fields = await db.rawAllFields();
    final attachments = <Map<String, String>>[];
    final dir = await _attachmentsDir();
    if (await dir.exists()) {
      for (final file in dir.listSync().whereType<File>()) {
        if (p.extension(file.path) != '.bin') continue;
        final bytes = await file.readAsBytes();
        if (bytes.length > maxBytes ~/ 4) continue;
        attachments.add({
          'name': p.basename(file.path),
          'base64': base64Encode(bytes),
        });
      }
    }
    final payload = jsonEncode({
      'format': 'odot-local-backup',
      'version': 1,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'fields': fields,
      'attachments': attachments,
    });
    final bytes = utf8.encode(payload);
    if (bytes.length > maxBytes) {
      throw const FormatException('The local backup is too large.');
    }
    final dirOut = await getTemporaryDirectory();
    final file = File(
      p.join(
        dirOut.path,
        'odot-local-backup-${DateTime.now().millisecondsSinceEpoch}.json',
      ),
    );
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Future<int> restore(OdotDb db, Uint8List bytes) async {
    if (bytes.length > maxBytes)
      throw const FormatException('That backup is too large.');
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map || decoded['format'] != 'odot-local-backup') {
      throw const FormatException('That is not an Odot local backup.');
    }
    final fields = decoded['fields'];
    if (fields is! List)
      throw const FormatException('The backup has no fields.');
    final rows = <Map<String, Object?>>[];
    for (final row in fields) {
      if (row is! Map) continue;
      final entity = row['entity']?.toString();
      final entityId = row['entity_id']?.toString();
      final field = row['field']?.toString();
      final value = row['value'];
      final ts = (row['ts'] as num?)?.toInt();
      final device = row['device']?.toString();
      if (entity == null ||
          entityId == null ||
          field == null ||
          value is! String ||
          ts == null ||
          device == null) {
        continue;
      }
      rows.add({
        'entity': entity,
        'entity_id': entityId,
        'field': field,
        'value': value,
        'ts': ts,
        'device': device,
      });
    }
    await db.restoreSnapshot(rows);
    final attachments = decoded['attachments'];
    if (attachments is List) {
      final dir = await _attachmentsDir();
      if (!await dir.exists()) await dir.create(recursive: true);
      for (final entry in attachments) {
        if (entry is! Map) continue;
        final name = entry['name']?.toString();
        final encoded = entry['base64']?.toString();
        if (name == null || encoded == null || p.basename(name) != name)
          continue;
        try {
          await File(p.join(dir.path, name))
              .writeAsBytes(base64Decode(encoded), flush: true);
        } on Object {
          // One unreadable attachment must not undo the rest of the restore.
        }
      }
    }
    return rows.length;
  }

  Future<Directory> _attachmentsDir() async {
    final base = await getApplicationSupportDirectory();
    return Directory(p.join(base.path, 'attachments'));
  }
}
