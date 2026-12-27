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
      isNew = j['new'] == true,
      emd = '${j['emd'] ?? ''}';

  final int i;
  final String name, title, file, note, hint, handNote;

  /// 'exempt' (the EMD exemption certificate) or 'paid' (the EMD payment proof): a paper of the EMD card, shown there
  /// and only with the choice it goes with. '' for every other paper.
  final String emd;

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
      wrong = '${j['wrong'] ?? ''}',
      options = [for (final o in (j['options'] as List?) ?? const []) '$o'],
      emd = j['emd'] == true;

  final String name, label, group, hint, ask, wrong;
  final bool isTable;
  final List<String> columns;

  /// The values to choose from, for a detail that is a choice (the EMD question); empty for a detail that is typed.
  final List<String> options;

  /// A detail of the EMD card: the choice itself (it has [options]) or a payment detail (asked only with "Paid").
  final bool emd;
  String value;
  final List<List<String>> rows;
}

/// A saved company paper the bid does not carry: the bidder may tick it to add it at the end of the bid.
class FixExtra {
  FixExtra.fromJson(Map<String, dynamic> j) : name = '${j['name'] ?? ''}', title = '${j['title'] ?? j['name'] ?? ''}';
  final String name, title;
}

/// A saved paper that goes with the experience paper (a work order, a contract, a completion certificate). [sure]: the
/// server is sure it is one (ticked until the bidder changes the list); else [why] says why the bidder is asked.
class FixWork {
  FixWork.fromJson(Map<String, dynamic> j)
    : name = '${j['name'] ?? ''}',
      title = '${j['title'] ?? j['name'] ?? ''}',
      why = '${j['why'] ?? ''}',
      sure = j['sure'] == true,
      on = j['on'] == true;
  final String name, title, why;
  final bool sure, on;
}

/// The EMD question of this tender, as the server (bid_needs.with_emd_choice) gives it.
class FixEmd {
  FixEmd.fromJson(Map<String, dynamic> j)
    : message = '${j['message'] ?? ''}',
      amount = '${j['amount'] ?? ''}',
      choice = '${j['choice'] ?? ''}',
      wrong = '${j['wrong'] ?? ''}',
      certificate = '${j['certificate'] ?? ''}',
      proof = '${j['proof'] ?? ''}',
      allowed = j['allowed'] != false;

  /// What to tell the bidder (the amount, the certificate found, or that exemption is not allowed).
  final String message, amount;

  /// 'exempt', 'paid' or '' (nothing chosen yet).
  final String choice;

  /// What is wrong with the EMD as the form stands ('' when it is in order).
  final String wrong;

  /// The names of the papers that carry the exemption and the payment proof.
  final String certificate, proof;

  /// False when the tender rules an exemption out: only "paid" can be chosen.
  final bool allowed;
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
      extraOptions = [
        for (final e in (j['extra_options'] as List?) ?? const []) FixExtra.fromJson(e as Map<String, dynamic>),
      ],
      extra = [for (final e in (j['extra'] as List?) ?? const []) '$e'],
      worksPaper = j['works'] is Map<String, dynamic> ? '${(j['works'] as Map<String, dynamic>)['paper'] ?? ''}' : '',
      works = [
        if (j['works'] is Map<String, dynamic>)
          for (final w in ((j['works'] as Map<String, dynamic>)['items'] as List?) ?? const [])
            FixWork.fromJson(w as Map<String, dynamic>),
      ],
      openPapers = (j['open_papers'] as num?)?.toInt() ?? 0,
      openDetails = (j['open_details'] as num?)?.toInt() ?? 0,
      toCheck = (j['to_check'] as num?)?.toInt() ?? 0,
      alert = '${j['alert'] ?? ''}',
      saved = j['saved'] == true,
      note = '${j['note'] ?? ''}',
      done = '${j['done'] ?? ''}',
      emd = j['emd'] is Map<String, dynamic> && (j['emd'] as Map<String, dynamic>).isNotEmpty
          ? FixEmd.fromJson(j['emd'] as Map<String, dynamic>)
          : null;

  /// The EMD question; null when the tender asks for no EMD (or the server is an older one).
  final FixEmd? emd;

  final String tenderRef, tenderTitle, firm, alert, done, note;
  final bool saved;
  final bool client;
  final List<FixPaper> papers;
  final List<FixDetail> details;

  /// Other saved company papers (not used by the bid) and the file names ticked to be added at the end.
  final List<FixExtra> extraOptions;
  final List<String> extra;

  /// The work orders offered with the experience paper [worksPaper] (empty when the tender asks for none, or the
  /// server is an older one).
  final String worksPaper;
  final List<FixWork> works;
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
      current = '${j['current'] ?? ''}',
      canChangeFirm = j['can_change_firm'] == true,
      sent = j['sent'] == true,
      form = j['form'] is Map<String, dynamic> ? FixForm.fromJson(j['form'] as Map<String, dynamic>) : null;

  /// The chat's form only: it was sent, and the bid documents are drafted in the chat.
  final bool sent;

  /// locked, none, start, working, firm, error or form.
  final String step, reason, message, error, bidFirm, ownFirm;

  /// On the "firm" step: the answer given before ('own' or 'client') when the bidder asked to change it, else ''.
  final String current;

  /// On the form: the bid names another firm than the saved company, so "whose bid is this" can be answered again.
  final bool canChangeFirm;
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
/// A paper of the new bid and the upload box it goes in now ([box]: the key of one of [NewBidFiles.slots]).
class NewBidPaper {
  NewBidPaper.fromJson(Map<String, dynamic> j)
    : id = '${j['id'] ?? ''}',
      title = '${j['title'] ?? j['file'] ?? ''}',
      file = '${j['file'] ?? ''}',
      box = '${j['box'] ?? ''}';
  final String id, title, file, box;
}

/// How the new bid's files come: one Word file ('one') or separate PDF files for the portal's upload boxes
/// ('separate'), each checked against the two limits. [boxes]: the boxes the tender itself names (empty when it names
/// none - the usual ones are then used); [slots]: key -> box a paper can go in.
class NewBidFiles {
  NewBidFiles.fromJson(Map<String, dynamic> j)
    : mode = '${j['mode'] ?? 'one'}',
      suggested = '${j['suggested'] ?? 'one'}',
      mb = (j['mb'] as num?)?.toInt() ?? 10,
      pages = (j['pages'] as num?)?.toInt() ?? 100,
      letters = '${j['letters'] ?? ''}',
      boxes = [for (final b in (j['boxes'] as List?) ?? const []) '$b'],
      slots = {
        for (final s in (j['slots'] as List?) ?? const [])
          '${(s as Map<String, dynamic>)['key'] ?? ''}': '${s['box'] ?? ''}',
      },
      papers = [
        for (final p in (j['papers'] as List?) ?? const []) NewBidPaper.fromJson(p as Map<String, dynamic>),
      ];
  final String mode, suggested, letters;
  final int mb, pages;
  final List<String> boxes;
  final Map<String, String> slots;
  final List<NewBidPaper> papers;
  bool get separate => mode == 'separate';
}

/// One line of the separate files prepared: a file with its size, pages and box - or a note ([file] empty).
class NewBidFileRow {
  NewBidFileRow.fromJson(Map<String, dynamic> j)
    : file = '${j['file'] ?? ''}',
      line = '${j['line'] ?? ''}',
      note = '${j['note'] ?? ''}',
      ok = j['ok'] != false,
      empty = j['empty'] == true;
  final String file, line, note;
  final bool ok, empty;
}

/// The separate files as the server prepared them. [ok]: every file is within the limit; [lettersPdf]: the letters
/// came as a PDF (false: they are a Word file in the zip).
class NewBidFilesMade {
  NewBidFilesMade.fromJson(Map<String, dynamic> j)
    : name = '${j['name'] ?? ''}',
      ok = j['ok'] != false,
      lettersPdf = j['letters_pdf'] != false,
      rows = [for (final r in (j['rows'] as List?) ?? const []) NewBidFileRow.fromJson(r as Map<String, dynamic>)];
  final String name;
  final bool ok, lettersPdf;
  final List<NewBidFileRow> rows;
}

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
      notes = [for (final a in (j['notes'] as List?) ?? const []) '$a'],
      files = j['files'] is Map<String, dynamic> ? NewBidFiles.fromJson(j['files'] as Map<String, dynamic>) : null;

  /// The file choice of a finished draft; null on an older server (the one Word file is then the only download).
  final NewBidFiles? files;

  /// not_saved, client, gate, send, waiting, rejected, papers, ready, working, error or done.
  final String step, reason, error, ref;
  final Map<String, String> company, values; // company: the missing field -> its label; values: what is saved
  final List<String> assets, steps, byHand, notes;
  final int elapsed;
  final List<NewBidAsk> ask;
}
