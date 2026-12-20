import 'dart:typed_data';

/// Fix issues, as the server (fix_flow.py) reports it: the step the bidder is on and, at the form step, the form.
class FixPaper {
  FixPaper.fromJson(Map<String, dynamic> j)
    : i = (j['i'] as num?)?.toInt() ?? 0,
      name = '${j['name'] ?? ''}',
      title = '${j['title'] ?? j['name'] ?? ''}',
      state = '${j['state'] ?? 'missing'}',
      file = '${j['file'] ?? ''}',
      note = '${j['note'] ?? ''}',
      hint = '${j['hint'] ?? ''}',
      handNote = '${j['hand_note'] ?? ''}',
      matrix = j['matrix'] == true,
      mayNa = j['may_na'] == true,
      na = j['na'] == true,
      picked = j['picked'] == true,
      isNew = j['new'] == true;

  final int i;
  final String name, title, file, note, hint, handNote;

  /// found, check (a saved file that is expired or may be the wrong one), missing, made (the app prepares it) or na.
  final String state;
  final bool matrix, mayNa, na, picked, isNew;
}

class FixDetail {
  FixDetail.fromJson(Map<String, dynamic> j)
    : name = '${j['name'] ?? ''}',
      label = '${j['label'] ?? ''}',
      group = '${j['group'] ?? ''}',
      hint = '${j['hint'] ?? ''}',
      ask = '${j['ask'] ?? ''}',
      isTable = j['type'] == 'table',
      columns = [for (final c in (j['columns'] as List?) ?? const []) '$c'],
      value = '${j['value'] ?? ''}',
      rows = [
        for (final r in (j['rows'] as List?) ?? const []) [for (final c in (r as List)) '$c'],
      ],
      wrong = '${j['wrong'] ?? ''}';

  final String name, label, group, hint, ask, wrong;
  final bool isTable;
  final List<String> columns;
  String value;
  final List<List<String>> rows;
}

class FixForm {
  FixForm.fromJson(Map<String, dynamic> j)
    : tenderRef = '${(j['tender'] as Map?)?['ref'] ?? ''}',
      tenderTitle = '${(j['tender'] as Map?)?['title'] ?? ''}',
      client = j['client'] == true,
      firm = '${j['firm'] ?? ''}',
      papers = [
        for (final p in (j['papers'] as List?) ?? const []) FixPaper.fromJson(p as Map<String, dynamic>),
      ],
      details = [
        for (final d in (j['details'] as List?) ?? const []) FixDetail.fromJson(d as Map<String, dynamic>),
      ],
      openPapers = (j['open_papers'] as num?)?.toInt() ?? 0,
      openDetails = (j['open_details'] as num?)?.toInt() ?? 0,
      toCheck = (j['to_check'] as num?)?.toInt() ?? 0,
      alert = '${j['alert'] ?? ''}',
      saved = j['saved'] == true,
      note = '${j['note'] ?? ''}',
      done = '${j['done'] ?? ''}';

  final String tenderRef, tenderTitle, firm, alert, done, note;
  final bool saved;
  final bool client;
  final List<FixPaper> papers;
  final List<FixDetail> details;
  final int openPapers, openDetails, toCheck;
}

class FixFlow {
  FixFlow.fromJson(Map<String, dynamic> j)
    : step = '${j['step'] ?? 'none'}',
      reason = '${j['reason'] ?? ''}',
      message = '${j['message'] ?? ''}',
      error = '${j['error'] ?? ''}',
      bidFirm = '${j['bid_firm'] ?? ''}',
      ownFirm = '${j['own_firm'] ?? ''}',
      form = j['form'] is Map<String, dynamic> ? FixForm.fromJson(j['form'] as Map<String, dynamic>) : null;

  /// locked, none, start, working, firm, error or form.
  final String step, reason, message, error, bidFirm, ownFirm;
  final FixForm? form;
}

/// A saved document the bidder can use for a paper.
class SavedDoc {
  SavedDoc.fromJson(Map<String, dynamic> j) : id = '${j['id'] ?? ''}', name = '${j['name'] ?? ''}';
  final String id, name;
}

/// The escalation matrix box's starting rows (Level 1 to 4) and the support phone typed in the form.
class MatrixStart {
  MatrixStart.fromJson(Map<String, dynamic> j)
    : columns = [for (final c in (j['columns'] as List?) ?? const []) '$c'],
      rows = [
        for (final r in (j['rows'] as List?) ?? const []) [for (final c in (r as List)) '$c'],
      ],
      phone = '${j['phone'] ?? ''}';
  final List<String> columns;
  final List<List<String>> rows;
  final String phone;
}

/// The form looked at again: what is still wrong (paper or detail name -> why).
class FixCheck {
  FixCheck.fromJson(Map<String, dynamic> j)
    : papers = {for (final e in ((j['papers'] as Map?) ?? const {}).entries) '${e.key}': '${e.value}'},
      details = {for (final e in ((j['details'] as Map?) ?? const {}).entries) '${e.key}': '${e.value}'},
      cautions = [for (final c in (j['cautions'] as List?) ?? const []) '$c'],
      inOrder = j['in_order'] == true,
      strict = j['strict'] == true;
  final Map<String, String> papers, details;
  final List<String> cautions;
  final bool inOrder, strict;
}

class UpdatePaper {
  UpdatePaper.fromJson(Map<String, dynamic> j)
    : file = '${j['file'] ?? ''}',
      name = '${j['name'] ?? ''}',
      ticked = j['ticked'] == true,
      hit = '${j['hit'] ?? ''}';
  final String file, name, hit;
  final bool ticked;
}

/// "Update my bid", as the server (fix_update.py) reports it.
class FixUpdate {
  FixUpdate.fromJson(Map<String, dynamic> j)
    : step = '${j['step'] ?? 'not_saved'}',
      reason = '${j['reason'] ?? ''}',
      message = '${j['message'] ?? ''}',
      error = '${j['error'] ?? ''}',
      files = [for (final f in (j['files'] as List?) ?? const []) '$f'],
      pdf = j['pdf'] == true,
      name = '${j['name'] ?? ''}',
      kind = '${j['kind'] ?? ''}',
      describe = '${j['describe'] ?? ''}',
      adviceTitle = '${(j['advice'] as Map?)?['title'] ?? ''}',
      adviceWhy = '${(j['advice'] as Map?)?['why'] ?? ''}',
      adviceNotes = [for (final n in ((j['advice'] as Map?)?['notes'] as List?) ?? const []) '$n'],
      papers = [for (final p in (j['papers'] as List?) ?? const []) UpdatePaper.fromJson(p as Map<String, dynamic>)],
      filled = [for (final f in (j['filled'] as List?) ?? const []) '${(f as List)[0]}: ${f[1]}'],
      left = [for (final l in (j['left'] as List?) ?? const []) '$l'],
      added = [for (final a in (j['added'] as List?) ?? const []) '$a'],
      there = [for (final a in (j['there'] as List?) ?? const []) '$a'],
      failed = [for (final a in (j['failed'] as List?) ?? const []) '$a'],
      leftOut = [for (final a in (j['left_out'] as List?) ?? const []) '$a'],
      notes = [for (final a in (j['notes'] as List?) ?? const []) '$a'];

  /// not_saved, need_file, word, pdf, working, error or done.
  final String step, reason, message, error, name, kind, describe, adviceTitle, adviceWhy;
  final List<String> files, adviceNotes, filled, left, added, there, failed, leftOut, notes;
  final bool pdf;
  final List<UpdatePaper> papers;
}

/// A file the server sends back (the updated bid).
class FixDownload {
  FixDownload(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
}

class NewBidAsk {
  NewBidAsk.fromJson(Map<String, dynamic> j)
    : label = '${j['label'] ?? ''}',
      forms = [for (final f in (j['forms'] as List?) ?? const []) '$f'],
      applies = j['applies'] == true,
      condition = '${j['condition'] ?? ''}';
  final String label, condition;
  final List<String> forms;
  final bool applies; // a form that may not apply: a yes / no, not a detail to type
}

/// "Create new bid", as the server (fix_newbid.py) reports it.
class FixNewBid {
  FixNewBid.fromJson(Map<String, dynamic> j)
    : step = '${j['step'] ?? 'not_saved'}',
      reason = '${j['reason'] ?? ''}',
      error = '${j['error'] ?? ''}',
      company = {for (final e in ((j['company'] as Map?) ?? const {}).entries) '${e.key}': '${e.value}'},
      values = {for (final e in ((j['values'] as Map?) ?? const {}).entries) '${e.key}': '${e.value}'},
      assets = [for (final a in (j['assets'] as List?) ?? const []) '$a'],
      steps = [for (final a in (j['steps'] as List?) ?? const []) '$a'],
      elapsed = (j['elapsed'] as num?)?.toInt() ?? 0,
      ref = '${j['ref'] ?? ''}',
      ask = [for (final a in (j['ask'] as List?) ?? const []) NewBidAsk.fromJson(a as Map<String, dynamic>)],
      byHand = [for (final a in (j['by_hand'] as List?) ?? const []) '$a'],
      notes = [for (final a in (j['notes'] as List?) ?? const []) '$a'];

  /// not_saved, client, gate, send, waiting, rejected, papers, ready, working, error or done.
  final String step, reason, error, ref;
  final Map<String, String> company, values; // company: the missing field -> its label; values: what is saved
  final List<String> assets, steps, byHand, notes;
  final int elapsed;
  final List<NewBidAsk> ask;
}
