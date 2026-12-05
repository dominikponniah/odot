import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_js/flutter_js.dart';

/// The OpenTodo rich-note document envelope: `ydoc:v1:` + base64(Yjs update).
///
/// Odot writes the Markdown `description` projection for plain editors, but the
/// rich editor stores a Yjs document. This bridge runs the real Yjs library in
/// QuickJS/JSC so folds and projections use the same XML structure as the web
/// client instead of guessing at the binary format.
class RichNotes {
  RichNotes._();

  static JavascriptRuntime? _runtime;
  static Future<void>? _loading;

  static Future<void> _ensure() {
    final ready = _runtime;
    if (ready != null) return Future.value();
    final loading = _loading;
    if (loading != null) return loading;
    final run = () async {
      final yjs = await rootBundle.loadString('assets/yjs/yjs.bundle.js');
      final bridge = await rootBundle.loadString('assets/yjs/odot_notes.js');
      final runtime = getJavascriptRuntime(xhr: false);
      const polyfill = '''
if (typeof crypto === 'undefined') {
  globalThis.crypto = {
    getRandomValues: function (array) {
      for (var i = 0; i < array.length; i++) array[i] = Math.floor(Math.random() * 256);
      return array;
    }
  };
}
// Yjs fills newly built XML types before they are attached; that is expected
// here, so keep its "add type to a document" advisory out of the app log.
if (typeof console !== 'undefined' && console.warn) console.warn = function () {};
''';
      final result = runtime.evaluate('$polyfill\n$yjs\n$bridge');
      if (result.isError) {
        runtime.dispose();
        throw StateError('Yjs bridge failed: ${result.stringResult}');
      }
      _runtime = runtime;
    }();
    _loading = run;
    return run;
  }

  static Future<bool> isReadable(String value) async {
    final projected = await project(value);
    return projected != null;
  }

  /// The Markdown projection of [value], or null when this build cannot read it.
  static Future<String?> project(String value) async {
    if (value.isEmpty) return '';
    if (!value.startsWith('ydoc:v1:')) return null;
    await _ensure();
    final result = _runtime!.evaluate(
      'OdotNotes.projectResult(${jsonEncode(value)})',
    );
    if (result.isError) return null;
    try {
      final decoded = jsonDecode(result.stringResult);
      if (decoded is! Map || decoded['ok'] != true) return null;
      return decoded['text']?.toString() ?? '';
    } on Object {
      return null;
    }
  }

  /// Folds plain Markdown into a new body, returning a `ydoc:v1:` envelope.
  /// An unreadable existing value is replaced with a fresh document.
  static Future<String> fold(
    String existing,
    String description,
    int ts,
    String device,
  ) async {
    await _ensure();
    final result = _runtime!.evaluate(
      'OdotNotes.fold(${jsonEncode(existing)}, ${jsonEncode(description)}, $ts, ${jsonEncode(device)})',
    );
    if (result.isError) {
      throw StateError('Could not fold the note: ${result.stringResult}');
    }
    return result.stringResult;
  }

  /// Appends [text] as blocks at the end of the active body, tagged with
  /// [appendId]. Null when the document is unreadable.
  static Future<String?> foldAppend(
    String value,
    String appendId,
    String text,
  ) async {
    if (value.isEmpty) return null;
    await _ensure();
    final result = _runtime!.evaluate(
      'OdotNotes.foldAppend(${jsonEncode(value)}, ${jsonEncode(appendId)}, ${jsonEncode(text)})',
    );
    if (result.isError || result.stringResult == 'null') return null;
    return result.stringResult;
  }

  /// Keeps one copy of every append inserted concurrently, or null when there
  /// was nothing to deduplicate.
  static Future<String?> dedupeAppends(String value) async {
    if (value.isEmpty) return null;
    await _ensure();
    final result = _runtime!.evaluate(
      'OdotNotes.dedupeAppends(${jsonEncode(value)})',
    );
    if (result.isError || result.stringResult == 'null') return null;
    return result.stringResult;
  }

  /// The union of two documents. Unreadable sides keep the readable value.
  static Future<String> merge(String a, String b) async {
    if (a.isEmpty) return b;
    if (b.isEmpty) return a;
    await _ensure();
    final result = _runtime!.evaluate(
      'OdotNotes.merge(${jsonEncode(a)}, ${jsonEncode(b)})',
    );
    if (result.isError) return a;
    return result.stringResult;
  }

  /// The merged document and whether [b] added anything to [a]. A merge that
  /// only re-encodes the same state does not need to be queued again.
  static Future<({String doc, bool changed})> mergeInfo(
    String a,
    String b,
  ) async {
    if (b.isEmpty) return (doc: a, changed: false);
    if (a.isEmpty) return (doc: b, changed: true);
    await _ensure();
    final result = _runtime!.evaluate(
      'OdotNotes.mergeInfo(${jsonEncode(a)}, ${jsonEncode(b)})',
    );
    if (result.isError) return (doc: a, changed: false);
    try {
      final decoded = jsonDecode(result.stringResult);
      if (decoded is! Map) return (doc: a, changed: false);
      return (
        doc: decoded['doc']?.toString() ?? a,
        changed: decoded['changed'] == true,
      );
    } on Object {
      return (doc: a, changed: false);
    }
  }

  /// The JavaScript type of the first checklist item's `checked` attribute.
  /// The web client only treats a boolean as a checklist, so this is asserted
  /// when the bridge changes.
  static Future<String?> checkedType(String value) async {
    await _ensure();
    final result = _runtime!.evaluate(
      'OdotNotes.checkedInfo(${jsonEncode(value)})',
    );
    if (result.isError) return null;
    try {
      final decoded = jsonDecode(result.stringResult);
      if (decoded is! Map || decoded['ok'] != true) return null;
      return decoded['type']?.toString();
    } on Object {
      return null;
    }
  }

  static void dispose() {
    _runtime?.dispose();
    _runtime = null;
    _loading = null;
  }
}
