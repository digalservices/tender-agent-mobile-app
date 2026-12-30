import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../l10n/lang.dart';
import 'document_service.dart';
import 'file_open.dart';

/// Opens a saved company paper to look at, by the file name a form shows (29 Dec: the website has "View" beside a
/// paper; the phone's form only named the file). Returns what went wrong, or null when the paper opened.
/// Tests pass their own.
typedef PaperViewer = Future<String?> Function(String fileName);

String _stem(String name) {
  final n = name.trim().toLowerCase();
  final dot = n.lastIndexOf('.');
  return dot > 0 ? n.substring(0, dot) : n;
}

/// The saved document a form names: the exact name first, then ignoring capitals and the ending (.pdf) - the AI
/// sometimes drops the ending. Null when none is it. (The website's `_match_file`.)
CompanyDocument? matchPaper(String wanted, List<CompanyDocument> docs) {
  final exact = wanted.trim().toLowerCase();
  if (exact.isEmpty) return null;
  for (final d in docs) {
    if (d.name.trim().toLowerCase() == exact) return d;
  }
  for (final d in docs) {
    if (_stem(d.name) == _stem(wanted)) return d;
  }
  return null;
}

/// Whether "View" makes sense for a form's file line: a saved file's name - not "In your bid: ..." (a page of the
/// bidder's own bid, which is not among the saved documents).
bool canViewPaper(String file) {
  final f = file.trim();
  return f.isNotEmpty && !f.toLowerCase().startsWith('in your bid');
}

/// A paper opened a moment ago is kept for ten minutes: a saved file is many pieces in the database, and opening
/// the same paper twice would fetch them all again.
const _keptFor = Duration(minutes: 10);
const _keptMost = 4;
final _kept = <String, (DateTime, Uint8List)>{};

Future<String?> viewSavedPaper(String fileName) async {
  if (kIsWeb) return tr('Opening files works in the phone app (Android / iOS).');
  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return tr('Please log in again to open this paper.');
    final service = DocumentService();
    final doc = matchPaper(fileName, await service.watch(user.uid).first);
    if (doc == null) return tr('{name} is not among your saved documents.', {'name': fileName});
    final key = '${user.uid}/${doc.id}';
    final now = DateTime.now();
    _kept.removeWhere((_, v) => now.difference(v.$1) > _keptFor);
    var bytes = _kept[key]?.$2;
    if (bytes == null) {
      bytes = await service.read(user.uid, doc.id);
      while (_kept.length >= _keptMost) {
        _kept.remove(_kept.keys.first);
      }
      _kept[key] = (now, bytes);
    }
    return await saveAndOpen(doc.name, bytes);
  } catch (e) {
    return tr('Could not open {name}: {e}', {'name': fileName, 'e': e});
  }
}
