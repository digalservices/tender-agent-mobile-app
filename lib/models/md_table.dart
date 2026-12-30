/// What the eligibility table says of one requirement (its "Status" cell).
enum RowStatus { ok, missing, check }

final _okWord = RegExp(r'^(ok|okay|met|yes|available|complied|compliant|eligible|satisfied|held)\b');
final _missingWord = RegExp(r'^(missing|not\b|no\b|failed|fail\b|absent|gap\b|unavailable|ineligible)');
final _checkWord = RegExp(
  r'^(check|to\s+check|unclear|partial|partly|verify|confirm|pending|mismatch|review|doubt)',
);

/// Reads a Status cell: the server's instruction asks for "OK", "Missing" or "Check" as its first word (a note may
/// follow); a few near words are read too. Null when the cell says none of these - the table is then drawn as before.
RowStatus? readStatus(String cell) {
  final t = cell
      .replaceAll(RegExp(r'[*_`]'), '')
      .toLowerCase()
      .replaceFirst(RegExp(r'^[^a-z]+'), '');
  // ("Not applicable" is no gap: the requirement does not bind this bidder)
  if (RegExp(r'^(not\s+applicable|n\s*/\s*a\b|na\b)').hasMatch(t)) return RowStatus.ok;
  if (_missingWord.hasMatch(t)) return RowStatus.missing;
  if (_checkWord.hasMatch(t)) return RowStatus.check;
  if (_okWord.hasMatch(t)) return RowStatus.ok;
  return null;
}

/// A Markdown table split into its header and rows (cells with the Markdown still in them).
class MdTable {
  MdTable(this.header, this.rows);
  final List<String> header;
  final List<List<String>> rows;

  int _find(RegExp re) =>
      header.indexWhere((h) => re.hasMatch(h.toLowerCase().trim()));

  int get rankIndex => _find(RegExp(r'^(rank|#|priority)'));
  int get bidIndex => _find(RegExp(r'bid\s*no|bid\s*id'));

  /// The "Status" column of an eligibility table ("Status", "Our status"): -1 when there is none.
  int get statusIndex => _find(RegExp(r'^(our\s+)?status$'));

  /// An eligibility table: it has a Status column and EVERY row's status can be read (OK / Missing / Check). On a
  /// phone it is the short list of widgets/status_list.dart. A table of tenders (it has a Bid No) is never one.
  bool get isStatusTable {
    final s = statusIndex;
    return s >= 0 &&
        bidIndex < 0 &&
        header.length >= 2 &&
        rows.isNotEmpty &&
        rows.every((r) => readStatus(r[s]) != null);
  }

  RowStatus? statusOfRow(int r) => statusIndex < 0 ? null : readStatus(rows[r][statusIndex]);

  /// The number column of an eligibility table ("#", "Sl.", "No."): -1 when there is none.
  int get statusNumberIndex =>
      _find(RegExp(r'^(#|rank|sl\.?(\s*no\.?)?|s\.?\s*no\.?|sr\.?(\s*no\.?)?|no\.?)$'));

  /// The column that names the requirement: one headed so, else the first that is neither number nor status.
  int get statusNameIndex {
    final named = _find(
      RegExp(r'^(requirement|condition|criterion|criteria|eligibility|document|paper|item|particular)'),
    );
    if (named >= 0 && named != statusIndex && named != statusNumberIndex) return named;
    for (var c = 0; c < header.length; c++) {
      if (c != statusIndex && c != statusNumberIndex) return c;
    }
    return -1;
  }

  /// A table of tenders (Rank / Bid No / Tender ...). Only these become cards on a phone: they are wide, with long
  /// text in each row. A narrow table is a list (isListTable); a wide one keeps its grid and scrolls sideways.
  bool get isTenderTable =>
      header.length >= 4 &&
      (bidIndex >= 0 || rankIndex >= 0) &&
      _find(RegExp(r'tender|title|work')) >= 0;

  /// A narrow table - up to four columns, and not a table of tenders: on a phone it is shown as a list that fits the
  /// screen (widgets/table_list.dart). A wider one (a price bid: numbers side by side) keeps its grid.
  bool get isListTable => !isTenderTable && header.isNotEmpty && header.length <= 4;

  /// The serial-number column of a list table ("Sl.", "S. No.", "Sr", "No.", "#"): -1 when there is none, or when a
  /// cell under it is not a short number.
  int get serialIndex {
    final i = _find(RegExp(r'^(sl\.?|s\.?\s*no\.?|sr\.?(\s*no\.?)?|no\.?|#)$'));
    if (i < 0) return -1;
    final number = RegExp(r'^\d{1,3}\.?$');
    return rows.every((r) => number.hasMatch(r[i].replaceAll('*', '').trim())) ? i : -1;
  }

  /// The main column of a list table: the one with the most text, the serial number aside.
  int get nameIndex {
    final serial = serialIndex;
    var best = -1;
    var bestLen = -1;
    for (var c = 0; c < header.length; c++) {
      if (c == serial) continue;
      final len = rows.fold<int>(0, (n, r) => n + r[c].length);
      if (len > bestLen) {
        best = c;
        bestLen = len;
      }
    }
    return best;
  }

  /// The column that names the tender: "Tender" / "Title" / "Work", else the one with the longest text.
  int get titleIndex {
    final i = _find(RegExp(r'^(tender|title|work)'));
    if (i >= 0 && i != bidIndex && i != rankIndex) return i;
    var best = -1;
    var bestLen = -1;
    for (var c = 0; c < header.length; c++) {
      if (c == rankIndex || c == bidIndex) continue;
      final len = rows.fold<int>(
        0,
        (n, r) => n + (c < r.length ? r[c].length : 0),
      );
      if (len > bestLen) {
        best = c;
        bestLen = len;
      }
    }
    return best;
  }
}

final _separatorCell = RegExp(r'^:?-{2,}:?$');

List<String> _cells(String line) {
  var t = line.trim();
  if (t.startsWith('|')) t = t.substring(1);
  if (t.endsWith('|')) t = t.substring(0, t.length - 1);
  return [for (final c in t.split('|')) c.trim()];
}

/// Reads a Markdown table chunk (header line, a ---|--- line, then rows). Null when it is not one.
MdTable? parseMdTable(String chunk) {
  final lines = [
    for (final l in chunk.split('\n'))
      if (l.trim().startsWith('|')) l,
  ];
  if (lines.length < 3) return null;
  final header = _cells(lines[0]);
  final sep = _cells(lines[1]);
  if (sep.isEmpty || !sep.every(_separatorCell.hasMatch)) return null;
  final rows = <List<String>>[];
  for (final l in lines.skip(2)) {
    final c = _cells(l);
    rows.add([for (var i = 0; i < header.length; i++) i < c.length ? c[i] : '']);
  }
  return MdTable(header, rows);
}
