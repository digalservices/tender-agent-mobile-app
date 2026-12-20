import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/fix_flow.dart';
import '../services/api_client.dart';
import '../services/file_open.dart';
import '../theme.dart';
import '../widgets/sky_app_bar.dart';
import 'fix_form_screen.dart';

/// Saves the downloaded file and opens it; returns an error text or null. Tests pass their own.
typedef FileSaver = Future<String?> Function(String name, Uint8List bytes);

/// Update my bid: the bidder's own bid file is kept as it is, with its blanks filled and the missing papers added at its end.
/// The work runs on the server (the same as on the website); this page shows where it stands and downloads the result.
class FixUpdateScreen extends StatefulWidget {
  const FixUpdateScreen({
    super.key,
    required this.api,
    this.pollEvery = const Duration(seconds: 2),
    this.pick = pickPaperFile,
    this.save = saveAndOpen,
  });
  final ApiClient api;
  final Duration pollEvery;
  final PaperPicker pick;
  final FileSaver save;

  @override
  State<FixUpdateScreen> createState() => _FixUpdateScreenState();
}

class _FixUpdateScreenState extends State<FixUpdateScreen> {
  FixUpdate? _u;
  String? _error;
  bool _busy = false;
  Timer? _timer;
  String? _file; // the Word / PDF file chosen when the bid has several
  final _ticked = <String, bool>{}; // a PDF bid's papers: file -> ticked
  String? _tickedFor; // the PDF the ticks were made for

  @override
  void initState() {
    super.initState();
    _run(widget.api.fixUpdate);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _message(Object e) => e is ApiException ? e.message : tr('Could not reach the server. Please try again.');

  Future<void> _run(Future<FixUpdate> Function() call) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _take(await call());
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _take(FixUpdate u) {
    if (!mounted) return;
    if (u.step == 'pdf' && _tickedFor != u.name) {
      _ticked
        ..clear()
        ..addEntries(u.papers.map((p) => MapEntry(p.file, p.ticked)));
      _tickedFor = u.name;
    }
    setState(() => _u = u);
    _timer?.cancel();
    if (u.step == 'working') {
      _timer = Timer(widget.pollEvery, () async {
        try {
          _take(await widget.api.fixUpdate());
        } catch (_) {
          _take(u);
        }
      });
    }
  }

  Future<void> _giveFile() async {
    final PickedPaper? f;
    try {
      f = await widget.pick();
    } catch (e) {
      if (mounted) setState(() => _error = tr('Could not open the file picker: {e}', {'e': e}));
      return;
    }
    if (f == null) return;
    final file = f;
    await _run(() => widget.api.fixUpdateFile(file.name, file.data));
  }

  Future<void> _download() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final f = await widget.api.fixUpdateDownload();
      final err = await widget.save(f.name, f.bytes);
      if (err != null && mounted) setState(() => _error = err);
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _fillLeft(FixUpdate u) async {
    final typed = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => LeftSheet(labels: u.left),
    );
    if (typed != null && typed.isNotEmpty) await _run(() => widget.api.fixUpdateLeft(typed));
  }

  Widget _note(String text, {Color color = AppColors.muted, Key? key, Map<String, Object?>? args}) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: TrText(text, args: args, key: key, style: TextStyle(color: color, fontSize: 13.5, height: 1.4)),
  );

  Widget _centre(List<Widget> children) => Center(
    child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: children)),
  );

  Widget _line(String text, {Color? color}) =>
      Padding(padding: const EdgeInsets.only(top: 4), child: Text(text, style: TextStyle(fontSize: 13.5, height: 1.35, color: color)));

  Widget _body(FixUpdate u) {
    switch (u.step) {
      case 'not_saved':
        return _centre([const TrText('Save your papers and details first.', key: ValueKey('up-not-saved'))]);
      case 'working':
        return _centre([
          const CircularProgressIndicator(key: ValueKey('up-working')),
          const SizedBox(height: 16),
          if (u.message.isNotEmpty) Text(u.message, textAlign: TextAlign.center),
          _note('This can take a minute. You can leave this page; it keeps going.'),
        ]);
      case 'error':
        return _centre([
          Text(u.error, key: const ValueKey('up-failed'), style: const TextStyle(color: Color(0xFFDC2626)), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(key: const ValueKey('up-again'), onPressed: _busy ? null : () => _run(widget.api.fixUpdateReset), child: const TrText('Try again')),
        ]);
      case 'need_file':
        return _centre([
          const TrText(
            "Your bid's file is not held here any more. Choose it once more (a Word or PDF file) to update it.",
            key: ValueKey('up-need-file'),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton(key: const ValueKey('up-give-file'), onPressed: _busy ? null : _giveFile, child: const TrText("Choose your bid's file")),
        ]);
      case 'word':
        final pick = _file != null && u.files.contains(_file) ? _file! : u.files.first;
        return ListView(padding: const EdgeInsets.all(16), children: [
          const TrText('Update my bid', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          _note('Your own bid is kept as it is: its blanks are filled from your saved details and the missing papers are added at the end.'),
          const SizedBox(height: 10),
          if (u.files.length > 1) ...[
            const TrText('Which Word file is your bid?'),
            for (final f in u.files)
              ListTile(
                key: ValueKey('up-file-$f'),
                dense: true,
                title: Text(f),
                leading: Icon(f == pick ? Icons.radio_button_checked : Icons.radio_button_off, color: AppColors.blue),
                onTap: () => setState(() => _file = f),
              ),
          ] else
            Text(pick, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          FilledButton(
            key: const ValueKey('up-go-word'),
            onPressed: _busy ? null : () => _run(() => widget.api.fixUpdateWord(pick)),
            child: const TrText('Update my bid'),
          ),
        ]);
      case 'pdf':
        final chosen = [for (final p in u.papers) if (_ticked[p.file] ?? p.ticked) p.file];
        return ListView(padding: const EdgeInsets.all(16), children: [
          const TrText('Update my bid', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(u.name, style: const TextStyle(fontWeight: FontWeight.w700)),
          _line(u.describe),
          const SizedBox(height: 8),
          Text(u.adviceTitle, key: const ValueKey('up-advice'), style: const TextStyle(fontWeight: FontWeight.w800)),
          _line(u.adviceWhy),
          for (final n in u.adviceNotes) _line(n, color: AppColors.muted),
          const SizedBox(height: 12),
          if (u.papers.isEmpty)
            _note('There is no paper to add to this PDF.')
          else ...[
            const TrText('Papers to add at the end - untick what you do not want', style: TextStyle(fontWeight: FontWeight.w800)),
            for (final p in u.papers)
              CheckboxListTile(
                key: ValueKey('up-paper-${p.file}'),
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _ticked[p.file] ?? p.ticked,
                title: Text(p.name),
                subtitle: p.hit.isEmpty ? null : Text(p.hit),
                onChanged: (v) => setState(() => _ticked[p.file] = v ?? false),
              ),
          ],
          const SizedBox(height: 12),
          FilledButton(
            key: const ValueKey('up-go-pdf'),
            onPressed: _busy || chosen.isEmpty ? null : () => _run(() => widget.api.fixUpdatePdf(u.name, chosen)),
            child: chosen.isEmpty ? const TrText('Update this PDF') : TrText('Update this PDF ({n})', args: {'n': chosen.length}),
          ),
          _note("Your bid's own pages are never written on. Have the Word file? Give it instead:"),
          TextButton(key: const ValueKey('up-give-file'), onPressed: _busy ? null : _giveFile, child: const TrText("Choose your bid's Word file")),
        ]);
      case 'done':
        return _done(u);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _done(FixUpdate u) {
    final pdf = u.kind == 'pdf';
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text(u.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      const SizedBox(height: 6),
      if (pdf)
        TrText('{n} papers added at the end. Your own pages are not changed.', args: {'n': u.added.length}, key: const ValueKey('up-summary'))
      else
        TrText(
          '{filled} blanks filled, {added} papers added, {left} blanks still empty.',
          args: {'filled': u.filled.length, 'added': u.added.length, 'left': u.left.length},
          key: const ValueKey('up-summary'),
        ),
      const SizedBox(height: 14),
      FilledButton(
        key: const ValueKey('up-download'),
        onPressed: _busy ? null : _download,
        child: TrText(pdf ? 'Download updated bid (PDF)' : 'Download updated bid (Word)'),
      ),
      if (!pdf && u.left.isNotEmpty) ...[
        const SizedBox(height: 8),
        OutlinedButton(
          key: const ValueKey('up-left'),
          onPressed: _busy ? null : () => _fillLeft(u),
          child: TrText('Fill remaining blanks ({n})', args: {'n': u.left.length}),
        ),
      ],
      const SizedBox(height: 8),
      TextButton(key: const ValueKey('up-redo'), onPressed: _busy ? null : () => _run(widget.api.fixUpdateReset), child: const TrText('Update again')),
      const SizedBox(height: 10),
      ExpansionTile(
        key: const ValueKey('up-changes'),
        title: const TrText('What was changed'),
        children: [
          for (final f in u.filled) _line('${tr('Filled')} $f'),
          for (final a in u.added) _line('${tr('Added at the end:')} $a'),
          if (u.added.isNotEmpty) _line(tr("Your bid's own index and page numbers are not changed: add the papers above to it.")),
          for (final a in u.there) _line('${tr('Already in your bid, not added again:')} $a'),
          for (final a in u.leftOut) _line('${tr('Not added (you left it out):')} $a'),
          for (final a in u.failed) _line('${tr('Could not add (attach it separately):')} $a', color: const Color(0xFFDC2626)),
          for (final l in u.left) _line('${tr('Still empty:')} $l'),
          for (final n in u.notes) _line(n, color: AppColors.muted),
        ],
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final u = _u;
    return Scaffold(
      appBar: const SkyAppBar(title: TrText('Update my bid')),
      body: _error != null && u == null
          ? _centre([
              Text(_error!, key: const ValueKey('up-load-error'), style: const TextStyle(color: Color(0xFFDC2626)), textAlign: TextAlign.center),
              TextButton(key: const ValueKey('up-reload'), onPressed: () => _run(widget.api.fixUpdate), child: const TrText('Try again')),
            ])
          : u == null
          ? const Center(child: CircularProgressIndicator(key: ValueKey('up-loading')))
          : Column(children: [
              if (_error != null) Padding(padding: const EdgeInsets.all(8), child: Text(_error!, key: const ValueKey('up-error'), style: const TextStyle(color: Color(0xFFDC2626)))),
              if (_busy && u.step != 'working') const LinearProgressIndicator(),
              Expanded(child: _body(u)),
            ]),
    );
  }
}

/// The blanks the update had no detail for: one box each. An empty box leaves that blank.
class LeftSheet extends StatefulWidget {
  const LeftSheet({super.key, required this.labels, this.applies = const []});
  final List<String> labels;
  final List<bool> applies; // [i] true: that blank is a yes / no (does this form apply?)

  @override
  State<LeftSheet> createState() => LeftSheetState();
}

class LeftSheetState extends State<LeftSheet> {
  late final List<TextEditingController> _c = [for (final _ in widget.labels) TextEditingController()];
  final _yes = <int, bool>{};

  /// {blank number: what was typed, or "yes" / "no"}; a blank left alone is not in it.
  Map<String, String> _answers() {
    final out = <String, String>{};
    for (var i = 0; i < _c.length; i++) {
      if (_isYesNo(i)) {
        final v = _yes[i];
        if (v != null) out['$i'] = v ? 'yes' : 'no';
      } else if (_c[i].text.trim().isNotEmpty) {
        out['$i'] = _c[i].text.trim();
      }
    }
    return out;
  }

  bool _isYesNo(int i) => i < widget.applies.length && widget.applies[i];

  @override
  void dispose() {
    for (final c in _c) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.9),
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
            const TrText('Fill remaining blanks', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const TrText('Leave a box empty to keep that blank.', style: TextStyle(color: AppColors.muted, fontSize: 13)),
            const SizedBox(height: 10),
            for (var i = 0; i < _c.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _isYesNo(i)
                    ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(widget.labels[i], style: const TextStyle(fontWeight: FontWeight.w600)),
                        Wrap(spacing: 8, children: [
                          ChoiceChip(key: ValueKey('left-$i-yes'), label: const TrText('Yes, it applies'), selected: _yes[i] == true, onSelected: (_) => setState(() => _yes[i] = true)),
                          ChoiceChip(key: ValueKey('left-$i-no'), label: const TrText('No, leave this form out'), selected: _yes[i] == false, onSelected: (_) => setState(() => _yes[i] = false)),
                        ]),
                      ])
                    : TextField(
                        key: ValueKey('left-$i'),
                        controller: _c[i],
                        decoration: InputDecoration(labelText: widget.labels[i], isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                      ),
              ),
            FilledButton(
              key: const ValueKey('left-save'),
              onPressed: () => Navigator.pop(context, _answers()),
              child: const TrText('Save'),
            ),
          ]),
        ),
      ),
    );
  }
}
