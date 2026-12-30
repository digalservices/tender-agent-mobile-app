import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/fix_flow.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/paper_view.dart';
import '../theme.dart';
import '../widgets/sky_app_bar.dart';
import 'fix_newbid_screen.dart';
import 'fix_update_screen.dart';
import 'settings_screen.dart';

/// A file the bidder chose on the phone.
class PickedPaper {
  PickedPaper(this.name, this.data);
  final String name;
  final Uint8List data;
}

/// What a paper may be kept in (as on the website).
const fixPaperTypes = ['pdf', 'docx', 'jpg', 'jpeg', 'png'];

/// Opens the phone's file picker; null when nothing was chosen. Tests pass their own.
typedef PaperPicker = Future<PickedPaper?> Function();

Future<PickedPaper?> pickPaperFile() async {
  final picked = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: fixPaperTypes,
  );
  if (picked.isEmpty) return null;
  final f = picked.first;
  return PickedPaper(f.name, await f.readAsBytes());
}

/// Fix issues, after payment: the server reads the bid and makes the form; here the bidder sees which papers are
/// found, which are missing, and types the missing details. The progress is kept on the server, shared with the website.
class FixFormScreen extends StatefulWidget {
  const FixFormScreen({super.key, required this.api, this.pollEvery = const Duration(seconds: 2), this.pick = pickPaperFile, this.view = viewSavedPaper, this.chat = false, this.again = false});
  final ApiClient api;

  /// The chat's form, opened again under drafted bid documents ("Open the form again"): the sent form is shown, with
  /// a note that the documents exist already, and its button creates them once more.
  final bool again;

  /// The form of a "Create bid documents" message in the chat ([api] is then a [ChatFormApi]): the same form, but its
  /// button sends it for drafting and the page closes (popping `true`); nothing of "Fix issues" (Update my bid, Create new
  /// bid, start again) is offered.
  final bool chat;
  final Duration pollEvery;
  final PaperPicker pick;

  /// Opens a saved paper to look at ("View" beside a paper that has a file). Tests pass their own.
  final PaperViewer view;

  @override
  State<FixFormScreen> createState() => _FixFormScreenState();
}

class _FixFormScreenState extends State<FixFormScreen> {
  FixFlow? _flow;
  String? _error;
  bool _busy = false;
  bool _saved = false;
  Timer? _timer;
  final _fields = <String, TextEditingController>{};
  final _tables = <String, List<List<String>>>{}; // list details edited here: name -> rows
  String? _working; // what a paper action is doing now (shown at the top)

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _message(Object e) =>
      e is ApiException ? e.message : 'Could not reach the server. Please try again.';

  Future<void> _run(Future<FixFlow> Function() call) async {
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

  Future<void> _load() => _run(widget.api.fixFlow);

  void _take(FixFlow f) {
    if (!mounted) return;
    // a detail the server just filled from a paper shows in its box (what was typed here is left alone)
    for (final d in f.form?.details ?? const <FixDetail>[]) {
      final c = _fields[d.name];
      if (c != null && !d.isTable && c.text.trim().isEmpty && d.value.isNotEmpty) c.text = d.value;
    }
    setState(() => _flow = f);
    _timer?.cancel();
    if (f.step == 'working') {
      _timer = Timer(widget.pollEvery, () async {
        try {
          _take(await widget.api.fixFlow());
        } catch (_) {
          _take(f); // try again at the next tick
        }
      });
    } else if (f.step == 'start') {
      _run(widget.api.fixFlowStart);
    }
  }

  Map<String, Object> _typed() => {
    for (final e in _fields.entries) e.key: e.value.text,
    for (final e in _tables.entries) e.key: e.value,
  };

  bool _leaving = false;

  /// The page is left before the form is finished: the details typed so far are kept on the server first, so the form
  /// opens again with them (papers, ticks and the EMD choice are kept as they are made). A failure to save does not
  /// hold the bidder on the page.
  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    final typed = _typed();
    if (typed.isNotEmpty && _flow?.step == 'form' && _flow?.sent != true) {
      try {
        await widget.api.fixFlowValues(typed);
      } catch (_) {}
    }
    if (mounted) Navigator.of(context).pop();
  }

  /// True on a sent form that was opened again and may be sent once more.
  bool get _again => widget.chat && widget.again && _flow?.again == true;

  /// The chat's form: once it is sent the drafting runs in the chat, so this page closes (with `true`).
  void _sentBack() {
    if (widget.chat && mounted && _flow?.sent == true) Navigator.of(context).pop(true);
  }

  Future<void> _save() async {
    await _run(() => widget.api.fixFlowValues(_typed()));
    if (mounted && _error == null) setState(() => _saved = true);
  }

  /// "Save papers and details": what was typed is kept, the form is looked at again, and it is saved when everything is in
  /// order - else the bidder sees what is wrong and may save anyway (unless the server is strict).
  Future<void> _finish() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_typed().isNotEmpty) _take(await widget.api.fixFlowValues(_typed()));
      final found = await widget.api.fixCheck();
      if (mounted) setState(() => _checked = !found.inOrder);
      if (found.inOrder) {
        _take(await widget.api.fixSave());
        _sentBack();
      } else if (mounted) {
        final anyway = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const TrText('To put right'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final e in found.papers.entries) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('${e.key}: ${e.value}')),
                  for (final e in found.details.entries) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('${e.key}: ${e.value}')),
                  if (!found.strict)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: TrText('What is missing is left out of the bid, and an empty detail is printed as [TO FILL].', style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(key: const ValueKey('check-back'), onPressed: () => Navigator.pop(c, false), child: const TrText('Back to the form')),
              if (!found.strict) TextButton(key: const ValueKey('check-anyway'), onPressed: () => Navigator.pop(c, true), child: TrText(widget.chat ? 'Create anyway' : 'Save anyway')),
            ],
          ),
        );
        if (anyway == true) {
          _take(await widget.api.fixSave(anyway: true));
          _sentBack();
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _notNow() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const TrText('Start this fix again?'),
        content: const TrText('Your bid is read again and what you typed here is forgotten. Your payment stays.'),
        actions: [
          TextButton(key: const ValueKey('reset-no'), onPressed: () => Navigator.pop(c, false), child: const TrText('Cancel')),
          TextButton(key: const ValueKey('reset-yes'), onPressed: () => Navigator.pop(c, true), child: const TrText('Start again')),
        ],
      ),
    );
    if (yes == true) {
      for (final c in _fields.values) {
        c.dispose();
      }
      _fields.clear();
      _saved = false;
      await _run(widget.api.fixFlowReset);
    }
  }

  Widget _note(String text, {Color color = AppColors.muted, Key? key, Map<String, Object?>? args}) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: TrText(text, args: args, key: key, style: TextStyle(color: color, fontSize: 13.5, height: 1.4)),
  );

  Widget _centre(List<Widget> children) => Center(
    child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: children)),
  );

  Widget _body(FixFlow f) {
    switch (f.step) {
      case 'locked':
        return _centre([const TrText('Pay for Fix issues first.', key: ValueKey('fx-locked'))]);
      case 'none':
        return _centre([
          TrText(
            f.reason == 'old_report'
                ? 'This bid check was made before fixing was possible. Check your bid again.'
                : 'There is no bid check to fix yet.',
            key: const ValueKey('fx-none'),
            textAlign: TextAlign.center,
          ),
        ]);
      case 'working':
      case 'start':
        return _centre([
          const CircularProgressIndicator(key: ValueKey('fx-working')),
          const SizedBox(height: 16),
          if (f.message.isNotEmpty) Text(f.message, textAlign: TextAlign.center),
          _note('Reading your bid and making your form. You can leave this page; it keeps going.'),
        ]);
      case 'error':
        return _centre([
          Text(f.error, key: const ValueKey('fx-failed'), style: const TextStyle(color: Color(0xFFDC2626)), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(key: const ValueKey('fx-retry'), onPressed: _busy ? null : () => _run(widget.api.fixFlowStart), child: const TrText('Try again')),
        ]);
      case 'firm':
        return _centre([
          const TrText('Whose bid is this?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          TrText(
            'The bid is in the name of {bid}, but your saved company is {own}.',
            args: {'bid': f.bidFirm, 'own': f.ownFirm},
            key: const ValueKey('fx-firm-text'),
            textAlign: TextAlign.center,
          ),
          if (f.current.isNotEmpty) ...[
            const SizedBox(height: 8),
            _note('If you change the answer, the form is made again. The papers and details you typed here are cleared.', key: const ValueKey('fx-firm-warn')),
          ],
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('fx-firm-own'),
            onPressed: _busy ? null : () => _run(() => widget.api.fixFlowFirm('own')),
            child: TrText('It is a bid for {own}', args: {'own': f.ownFirm}),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: const ValueKey('fx-firm-client'),
            onPressed: _busy ? null : () => _run(() => widget.api.fixFlowFirm('client')),
            child: TrText('I am preparing it for {bid}', args: {'bid': f.bidFirm}),
          ),
          if (f.current.isNotEmpty)
            TextButton(
              key: const ValueKey('fx-firm-keep'),
              onPressed: _busy ? null : () => _run(() => widget.api.fixFlowFirm(f.current)),
              child: const TrText('Keep it as it is'),
            ),
        ]);
      default:
        final form = f.form;
        return form == null ? const SizedBox.shrink() : _form(form);
    }
  }

  static const _stateText = {
    'found': 'Found',
    'check': 'Please check',
    'missing': 'Missing',
    'made': 'We prepare it',
    'na': 'Not applicable',
  };

  Color _stateColour(String s) => switch (s) {
    'found' || 'made' => const Color(0xFF15803D),
    'check' => const Color(0xFFC2410C),
    'missing' => const Color(0xFFDC2626),
    _ => AppColors.muted,
  };

  /// One paper action: [what] is shown while it works; a refusal from the server is shown as the error.
  Future<void> _paperAction(String what, Future<FixFlow> Function() call) async {
    setState(() {
      _working = what;
      _error = null;
      _busy = true;
    });
    try {
      _take(await call());
      if (mounted) setState(() => _saved = false);
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) {
        setState(() {
          _working = null;
          _busy = false;
        });
      }
    }
  }

  Future<void> _upload(FixPaper p) async {
    final PickedPaper? f;
    try {
      f = await widget.pick();
    } catch (e) {
      if (mounted) setState(() => _error = tr('Could not open the file picker: {e}', {'e': e}));
      return;
    }
    if (f == null) return;
    final file = f;
    await _paperAction('Saving the paper and reading its number and validity...', () => widget.api.fixPaperFile(p.i, file.name, file.data));
  }

  Future<void> _chooseSaved(FixPaper p) async {
    List<SavedDoc> docs;
    try {
      docs = await widget.api.fixSaved();
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
      return;
    }
    if (!mounted) return;
    final doc = await showModalBottomSheet<SavedDoc>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * 0.7),
          child: docs.isEmpty
              ? const Padding(padding: EdgeInsets.all(24), child: TrText('You have no saved documents yet.', key: ValueKey('saved-none')))
              : ListView(
                  shrinkWrap: true,
                  children: [
                    for (final d in docs)
                      ListTile(key: ValueKey('saved-${d.id}'), title: Text(d.name), onTap: () => Navigator.pop(c, d)),
                  ],
                ),
        ),
      ),
    );
    if (doc != null) await _paperAction('Saving...', () => widget.api.fixPaperSaved(p.i, doc.id));
  }

  /// "Use <file> anyway" (30 Dec, as on the website): the app kept this saved file out of the bid - its hint says why
  /// - and the bidder overrules it in one tap. The file is looked up by its name in the saved documents.
  Future<void> _useAside(FixPaper p) async {
    List<SavedDoc> docs;
    try {
      docs = await widget.api.fixSaved();
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
      return;
    }
    if (!mounted) return;
    final want = p.asideFile.trim().toLowerCase();
    final found = docs.where((d) => d.name.trim().toLowerCase() == want);
    if (found.isEmpty) {
      setState(() => _error = tr('{file} is no longer in your saved documents.', {'file': p.asideFile}));
      return;
    }
    await _paperAction('Saving...', () => widget.api.fixPaperSaved(p.i, found.first.id));
  }

  Future<void> _matrix(FixPaper p) async {
    final done = await showModalBottomSheet<FixFlow>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _MatrixSheet(api: widget.api, index: p.i),
    );
    if (done != null) _take(done);
  }

  Future<void> _editRows(FixDetail d) async {
    final start = _tables[d.name] ?? d.rows;
    final rows = await showModalBottomSheet<List<List<String>>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _RowsSheet(title: d.label, columns: d.columns, rows: start),
    );
    if (rows != null) {
      setState(() {
        _tables[d.name] = rows;
        _saved = false;
      });
    }
  }

  Widget _action(String label, Key key, VoidCallback? onTap) =>
      OutlinedButton(key: key, onPressed: _busy ? null : onTap, child: TrText(label));

  final _more = <int>{}; // found papers whose buttons were opened with "Change"

  /// "View": the paper's saved file is opened in the phone's own viewer (29 Dec; the website shows it on the page).
  Future<void> _viewPaper(FixPaper p) async {
    setState(() {
      _working = 'Opening the paper...';
      _error = null;
      _busy = true;
    });
    String? problem;
    try {
      problem = await widget.view(p.file);
    } catch (e) {
      problem = tr('Could not open the file: {e}', {'e': e});
    }
    if (!mounted) return;
    setState(() {
      _working = null;
      _busy = false;
      _error = problem;
    });
  }

  /// The "View" button of a paper that has a saved file (none for a page of the bidder's own bid).
  List<Widget> _viewAction(FixPaper p) => [
    if (canViewPaper(p.file)) _action('View', ValueKey('paper-view-${p.i}'), () => _viewPaper(p)),
  ];

  Widget _actions(FixPaper p) {
    if (p.state == 'made') return const SizedBox.shrink();
    if (p.state == 'found' && !p.picked && !_more.contains(p.i)) {
      // Found (in the bid or already a file): the buttons wait behind "Change", so they do not crowd the list.
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Wrap(spacing: 8, children: [..._viewAction(p), _action('Change', ValueKey('paper-more-${p.i}'), () => setState(() => _more.add(p.i)))]),
      );
    }
    if (p.picked) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Wrap(spacing: 8, children: [..._viewAction(p), _action('Change', ValueKey('paper-change-${p.i}'), () => _paperAction('Taking it back...', () => widget.api.fixPaperChange(p.i)))]),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          ..._viewAction(p), // (a paper to check has a file: look at it before changing it)
          if (p.asideFile.isNotEmpty && !p.na)
            OutlinedButton.icon(
              key: ValueKey('paper-use-aside-${p.i}'),
              onPressed: _busy ? null : () => _useAside(p),
              icon: const Icon(Icons.attach_file, size: 18),
              label: Text(tr('Use {file} anyway', {'file': p.asideFile})),
            ),
          _action('Upload new', ValueKey('paper-upload-${p.i}'), () => _upload(p)),
          _action('Choose from saved', ValueKey('paper-saved-${p.i}'), () => _chooseSaved(p)),
          if (p.matrix) _action('Create for me', ValueKey('paper-create-${p.i}'), () => _matrix(p)),
          if (p.mayNa && p.emd.isEmpty)
            _action(
              p.na ? 'Needed after all' : 'Not applicable',
              ValueKey('paper-na-${p.i}'),
              () => _paperAction('Saving...', () => widget.api.fixPaperNa(p.i, !p.na)),
            ),
        ],
      ),
    );
  }

  Widget _paper(FixPaper p) => Container(
    key: ValueKey('paper-${p.i}'),
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(p.title, style: const TextStyle(fontWeight: FontWeight.w700))),
            const SizedBox(width: 8),
            TrText(
              _stateText[p.state] ?? p.state,
              key: ValueKey('paper-state-${p.i}'),
              style: TextStyle(color: _stateColour(p.state), fontWeight: FontWeight.w800, fontSize: 12.5),
            ),
          ],
        ),
        if (p.file.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(p.file, style: const TextStyle(color: AppColors.muted, fontSize: 12.5))),
        if (p.todo.isNotEmpty) ...[
          // a paper to check: what is wrong, then what to do (the website's two lines)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: TrText('Problem: {why}', args: {'why': p.problem.isNotEmpty ? p.problem : p.note}, key: ValueKey('paper-problem-${p.i}'), style: const TextStyle(color: Color(0xFFC2410C), fontSize: 12.5, fontWeight: FontWeight.w600)),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: TrText('What to do: {how}', args: {'how': tr(p.todo)}, key: ValueKey('paper-todo-${p.i}'), style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
          ),
        ] else if (p.note.isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: 4), child: Text(p.note, style: const TextStyle(color: Color(0xFFC2410C), fontSize: 12.5))),
        if (p.state == 'made' && p.handNote.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(p.handNote, style: const TextStyle(color: AppColors.muted, fontSize: 12.5))),
        if (p.state == 'missing' && p.hint.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(p.hint, style: const TextStyle(color: AppColors.muted, fontSize: 12.5))),
        _actions(p),
      ],
    ),
  );

  TextEditingController _controller(FixDetail d) =>
      _fields.putIfAbsent(d.name, () => TextEditingController(text: d.value));

  Widget _detail(FixDetail d) {
    if (d.isTable) {
      return Container(
        key: ValueKey('detail-${d.name}'),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(d.label, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            if ((_tables[d.name] ?? d.rows).isEmpty)
              const TrText('Nothing added yet.', style: TextStyle(color: AppColors.muted, fontSize: 12.5))
            else
              TrText('{n} rows added.', args: {'n': (_tables[d.name] ?? d.rows).length}, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(key: ValueKey('rows-${d.name}'), onPressed: _busy ? null : () => _editRows(d), child: const TrText('Edit rows')),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        key: ValueKey('detail-${d.name}'),
        controller: _controller(d),
        onChanged: (_) => setState(() => _saved = false),
        decoration: InputDecoration(
          labelText: d.label,
          helperText: d.hint.isEmpty ? null : d.hint,
          errorText: d.wrong.isEmpty ? null : d.wrong,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  bool _checked = false; // "Save papers and details" found something to put right: the EMD fault is then shown in red

  /// The bidder's choice for the EMD is kept on the server (what is typed in the form is kept first, so nothing is lost).
  Future<void> _chooseEmd(String choice) => _paperAction('Saving your choice...', () async {
    if (_typed().isNotEmpty) await widget.api.fixFlowValues(_typed());
    return widget.api.fixEmd(choice);
  });

  Widget _emdChoice(String label, String choice, FixEmd emd) {
    final on = emd.choice == choice;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          key: ValueKey('emd-$choice'),
          onPressed: _busy || on ? null : () => _chooseEmd(choice),
          icon: Icon(on ? Icons.radio_button_checked : Icons.radio_button_unchecked, size: 20, color: on ? const Color(0xFF15803D) : AppColors.muted),
          label: Align(
            alignment: Alignment.centerLeft,
            child: TrText(label, style: TextStyle(fontWeight: on ? FontWeight.w800 : FontWeight.w500, color: AppColors.ink)),
          ),
        ),
      ),
    );
  }

  /// The EMD, in one card on top of the form: how it is covered for THIS tender - exemption claimed (the certificate
  /// is shown, to change or to upload) or paid (the payment details and the proof). The app never decides this itself.
  Widget _emdCard(FixForm form) {
    final emd = form.emd;
    if (emd == null) return const SizedBox.shrink();
    FixPaper? paperNamed(String name) {
      for (final p in form.papers) {
        if (p.name == name) return p;
      }
      return null;
    }

    final certificate = paperNamed(emd.certificate);
    final proof = paperNamed(emd.proof);
    return Container(
      key: const ValueKey('emd-card'),
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TrText('EMD (Earnest Money Deposit)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          if (emd.message.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(emd.message, key: const ValueKey('emd-message'), style: const TextStyle(color: AppColors.muted, fontSize: 13.5, height: 1.4)),
            ),
          const SizedBox(height: 8),
          const TrText('How is the EMD covered for this tender?', style: TextStyle(fontWeight: FontWeight.w700)),
          if (emd.allowed) _emdChoice('Claim exemption (MSE certificate)', 'exempt', emd),
          _emdChoice('I have paid the EMD', 'paid', emd),
          if (emd.choice == 'exempt' && certificate != null) ...[
            const SizedBox(height: 10),
            if (certificate.emd.isNotEmpty)
              _paper(certificate)
            else
              // (a certificate the tender lists anyway, such as "MSME certificate": it stays with the papers below)
              TrText(
                'Certificate used: {file}. It is listed with the papers below.',
                args: {'file': certificate.file.isEmpty ? certificate.title : certificate.file},
                key: const ValueKey('emd-listed'),
                style: const TextStyle(color: AppColors.muted, fontSize: 13),
              ),
          ],
          if (emd.choice == 'paid') ...[
            const SizedBox(height: 10),
            for (final d in form.details)
              if (d.emd && d.options.isEmpty) _detail(d),
            if (proof != null && proof.emd.isNotEmpty) _paper(proof),
          ],
          if (emd.wrong.isNotEmpty && (_checked || emd.choice.isNotEmpty))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(emd.wrong, key: const ValueKey('emd-wrong'), style: const TextStyle(color: Color(0xFFDC2626), fontSize: 13, fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }

  /// Opens Settings (letterhead, signature, seal) from the Create new bid page. Null when nobody is signed in with
  /// Firebase (or Firebase is not running, as in tests): the page then shows no button.
  Future<void> Function()? _settingsOpener() {
    final User? current;
    try {
      current = FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
    if (current == null) return null;
    final User signedIn = current;   // (not empty from here: the button below keeps this one)
    return () => Navigator.of(context).push<void>(MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            appBar: const SkyAppBar(title: TrText('Settings')),
            body: SettingsScreen(user: signedIn, auth: AuthService()),
          ),
        ));
  }

  /// "Create new bid": its own page. When it comes back with `true`, papers must be given as files first: the form is read again.
  Future<void> _createNew() async {
    final again = await Navigator.of(context).push<bool>(MaterialPageRoute<bool>(builder: (_) => FixNewBidScreen(api: widget.api, onOpenSettings: _settingsOpener())));
    if (again == true && mounted) await _run(widget.api.fixFlow);
  }

  /// "Whose bid is this" asked again - only where the bid names another firm than the saved company.
  Widget _changeFirm() => _flow?.canChangeFirm == true
      ? TextButton(
          key: const ValueKey('fx-change-firm'),
          onPressed: _busy ? null : () => _run(widget.api.fixFlowAskFirm),
          child: const TrText('Change the firm for this bid'),
        )
      : const SizedBox.shrink();

  /// The form is saved: what is next. "Update my bid" works on the bidder's own file.
  Widget _savedPanel(FixForm form) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      if (form.tenderTitle.isNotEmpty) Text(form.tenderTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      if (form.client && form.firm.isNotEmpty)
        _note('This bid is for the client firm {firm}.', args: {'firm': form.firm}, key: const ValueKey('fx-client-firm')),
      _changeFirm(),
      const SizedBox(height: 10),
      if (form.done.isNotEmpty) Text(form.done, key: const ValueKey('fx-done'), style: const TextStyle(color: Color(0xFF15803D), fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      FilledButton(
        key: const ValueKey('fx-update'),
        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => FixUpdateScreen(api: widget.api))),
        child: const TrText('Update my bid'),
      ),
      _note('Your own bid, kept as it is, with its blanks filled and the missing papers added.'),
      const SizedBox(height: 14),
      FilledButton.tonal(key: const ValueKey('fx-create'), onPressed: _createNew, child: const TrText('Create new bid')),
      _note('A fresh bid drafted by the AI from the tender and your saved papers and details.'),
      const SizedBox(height: 14),
      OutlinedButton(
        key: const ValueKey('fx-reopen'),
        onPressed: _busy ? null : () => _run(widget.api.fixReopen),
        child: const TrText('Change papers or details'),
      ),
    ],
  );

  /// "Work orders": the saved papers that go with the experience paper. The ones the server is sure of come ticked;
  /// the ones it is not sure of come unticked with the reason. The bidder ticks and unticks.
  Widget _works(FixForm form) {
    if (form.works.isEmpty) return const SizedBox.shrink();
    Widget tile(int n) {
      final w = form.works[n];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CheckboxListTile(
            key: ValueKey('fx-work-$n'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: w.on,
            title: Text(w.title),
            subtitle: w.title == w.name ? null : Text(w.name),
            onChanged: _busy
                ? null
                : (on) {
                    final ticked = [
                      for (final e in form.works)
                        if (e.name == w.name ? on == true : e.on) e.name,
                    ];
                    _run(() => widget.api.fixWorks(ticked));
                  },
          ),
          if (!w.sure && w.why.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 40, bottom: 6),
              child: TrText(
                'Not sure: {why}. Tick it to add it.',
                args: {'why': w.why},
                key: ValueKey('fx-work-why-$n'),
                style: const TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            ),
        ],
      );
    }

    final firstAsked = form.works.indexWhere((w) => !w.sure);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      key: const ValueKey('fx-works'),
      children: [
        const SizedBox(height: 18),
        const TrText('Work orders', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        _note(
          'These saved papers go into the bid with "{paper}" - every page of each. Untick one you do not want in this bid.',
          args: {'paper': form.worksPaper},
        ),
        const SizedBox(height: 4),
        for (var n = 0; n < form.works.length; n++) ...[
          if (n == firstAsked)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: TrText(
                'Please check these - the app is not sure they are work orders',
                key: ValueKey('fx-works-ask'),
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          tile(n),
        ],
      ],
    );
  }

  /// "Other papers from your company profile": a check list; the ticked papers go at the end of the bid.
  Widget _extras(FixForm form) {
    if (form.extraOptions.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      key: const ValueKey('fx-extras'),
      children: [
        const SizedBox(height: 18),
        const TrText('Other papers from your company profile', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        _note('Tick the papers you also want in this bid. They are added at the end.'),
        const SizedBox(height: 4),
        for (var n = 0; n < form.extraOptions.length; n++)
          CheckboxListTile(
            key: ValueKey('fx-extra-$n'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: form.extra.contains(form.extraOptions[n].name),
            title: Text(form.extraOptions[n].title),
            subtitle: form.extraOptions[n].title == form.extraOptions[n].name ? null : Text(form.extraOptions[n].name),
            onChanged: _busy
                ? null
                : (on) {
                    final name = form.extraOptions[n].name;
                    final ticked = [
                      for (final e in form.extraOptions)
                        if (e.name == name ? on == true : form.extra.contains(e.name)) e.name,
                    ];
                    _run(() => widget.api.fixExtra(ticked));
                  },
          ),
      ],
    );
  }

  /// "Your bid will hold": the whole bid as the form stands now, only for reading (the server makes the list).
  Widget _holds(FixForm form) {
    final h = form.holds;
    if (h == null) return const SizedBox.shrink();
    Color tone(String t) => t == 'red'
        ? const Color(0xFFDC2626)
        : t == 'ok'
        ? const Color(0xFF15803D)
        : const Color(0xFF111827);
    return Container(
      key: const ValueKey('fx-holds'),
      width: double.infinity,
      margin: const EdgeInsets.only(top: 18, bottom: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFD6DCE5)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TrText(h.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          if (h.count.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(h.count, style: const TextStyle(color: AppColors.muted, fontSize: 13))),
          _note('Read this before you create. A paper shows here at once; a detail you typed shows after you press Save.'),
          for (var n = 0; n < h.parts.length; n++) ...[
            const SizedBox(height: 10),
            Text(
              h.parts[n].title,
              key: ValueKey('fx-holds-part-$n'),
              style: TextStyle(fontWeight: FontWeight.w700, color: tone(h.parts[n].tone)),
            ),
            for (final item in h.parts[n].items)
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 4),
                child: Text('\u2022 $item', style: TextStyle(fontSize: 13.5, height: 1.35, color: tone(h.parts[n].tone))),
              ),
            if (h.parts[n].note.isNotEmpty) _note(h.parts[n].note),
          ],
          if (h.last.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(h.last, style: const TextStyle(fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }

  Widget _form(FixForm form) {
    if (widget.chat && _flow?.sent == true && !_again) {
      return _centre([
        const TrText('This form was sent. The bid documents are drafted in the chat.', key: ValueKey('fx-chat-sent')),
        TextButton(key: const ValueKey('fx-chat-back'), onPressed: () => Navigator.of(context).maybePop(), child: const TrText('Back to the chat')),
      ]);
    }
    if (form.saved && form.done.isNotEmpty) return _savedPanel(form);
    final newBidNote = form.note;
    final withEmd = form.emd != null;
    final groups = <String, List<FixDetail>>{};
    for (final d in form.details) {
      if (withEmd && d.emd) continue; // (the EMD has its own card on top)
      groups.putIfAbsent(d.group.isEmpty ? 'Other details' : d.group, () => []).add(d);
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (form.tenderTitle.isNotEmpty) Text(form.tenderTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        if (form.firm.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(form.firm, style: const TextStyle(color: AppColors.muted))),
        _changeFirm(),
        if (_again)
          Container(
            key: const ValueKey('fx-again'),
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(10)),
            child: TrText(_flow!.againWarning, style: const TextStyle(color: Color(0xFF92400E), fontSize: 13.5, height: 1.4)),
          ),
        if (form.alert.isNotEmpty) _note(form.alert, color: const Color(0xFFC2410C), key: const ValueKey('fx-alert')),
        if (newBidNote.isNotEmpty) _note(newBidNote, color: const Color(0xFFC2410C), key: const ValueKey('fx-newbid-note')),
        const SizedBox(height: 10),
        TrText(
          '{papers} papers and {details} details still to add.',
          args: {'papers': form.openPapers, 'details': form.openDetails},
          key: const ValueKey('fx-open'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        if (form.toCheck > 0)
          _note('{n} papers need a look (expired or may be the wrong one).', args: {'n': form.toCheck}),
        const SizedBox(height: 14),
        _emdCard(form),
        const TrText('Papers', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        for (final p in form.papers)
          if (!(withEmd && p.emd.isNotEmpty)) _paper(p),
        _works(form),
        _extras(form),
        const SizedBox(height: 18),
        const TrText('Details', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        for (final e in groups.entries) ...[
          Padding(padding: const EdgeInsets.only(bottom: 6, top: 4), child: Text(e.key, style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700))),
          for (final d in e.value) _detail(d),
        ],
        _holds(form),
        // opened again: what the button does follows what was changed - only papers: the letters are kept
        if (_again && _flow!.againWords.isNotEmpty) _note(_flow!.againWords, key: const ValueKey('fx-again-words')),
        const SizedBox(height: 8),
        FilledButton(
          key: const ValueKey('fx-finish'),
          onPressed: _busy ? null : _finish,
          child: TrText(
            _again && (_flow!.againKind == 'papers' || _flow!.againKind == 'none')
                ? 'Update the papers'
                : widget.chat
                ? 'Create bid documents'
                : 'Save papers and details',
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const ValueKey('fx-save'),
          onPressed: _busy ? null : _save,
          child: const TrText('Save'),
        ),
        if (_saved) _note('Saved.', color: const Color(0xFF15803D), key: const ValueKey('fx-saved')),
        if (!widget.chat) TextButton(key: const ValueKey('fx-not-now'), onPressed: _busy ? null : _notNow, child: const TrText('Not now - start again')),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final f = _flow;
    // Leaving the form (the phone's back button, the back arrow) keeps what is typed first: see _leave.
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: _page(f),
    );
  }

  Widget _page(FixFlow? f) {
    return Scaffold(
      appBar: SkyAppBar(title: TrText(widget.chat ? 'Bid documents - your form' : 'Fix issues')),
      body: _error != null && f == null
          ? _centre([
              Text(_error!, key: const ValueKey('fx-load-error'), style: const TextStyle(color: Color(0xFFDC2626)), textAlign: TextAlign.center),
              TextButton(key: const ValueKey('fx-reload'), onPressed: _load, child: const TrText('Try again')),
            ])
          : f == null
          ? const Center(child: CircularProgressIndicator(key: ValueKey('fx-loading')))
          : Column(
              children: [
                if (_working != null)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Row(children: [
                      const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, key: ValueKey('fx-paper-working'))),
                      const SizedBox(width: 10),
                      Expanded(child: TrText(_working!)),
                    ]),
                  ),
                if (_error != null) Padding(padding: const EdgeInsets.all(8), child: Text(_error!, key: const ValueKey('fx-error'), style: const TextStyle(color: Color(0xFFDC2626)))),
                Expanded(child: _body(f)),
              ],
            ),
    );
  }
}


/// "Create for me" for the escalation matrix: Level 1 to 4 with a name, phone, e-mail and response time each. A level with
/// neither a name nor a phone is left out. The server makes the Word file (no AI) and the paper is answered by it.
class _MatrixSheet extends StatefulWidget {
  const _MatrixSheet({required this.api, required this.index});
  final ApiClient api;
  final int index;

  @override
  State<_MatrixSheet> createState() => _MatrixSheetState();
}

class _MatrixSheetState extends State<_MatrixSheet> {
  MatrixStart? _start;
  List<List<TextEditingController>> _cells = [];
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final r in _cells) {
      for (final c in r) {
        c.dispose();
      }
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final s = await widget.api.fixMatrixStart(widget.index);
      if (!mounted) return;
      setState(() {
        _start = s;
        _cells = [for (final r in s.rows) [for (final c in r) TextEditingController(text: c)]];
      });
    } catch (e) {
      if (mounted) setState(() => _error = e is ApiException ? e.message : tr('Could not reach the server. Please try again.'));
    }
  }

  Future<void> _make() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final done = await widget.api.fixMatrixMake(widget.index, [for (final r in _cells) [for (final c in r) c.text]]);
      if (mounted) Navigator.pop(context, done);
    } catch (e) {
      if (mounted) setState(() => _error = e is ApiException ? e.message : tr('Could not reach the server. Please try again.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _start;
    final cols = s?.columns ?? const <String>[];
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.9),
          child: s == null
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: _error != null
                      ? Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(_error!, key: const ValueKey('mx-load-error'), style: const TextStyle(color: Color(0xFFDC2626))),
                          TextButton(onPressed: _load, child: const TrText('Try again')),
                        ])
                      : const Center(child: CircularProgressIndicator(key: ValueKey('mx-loading'))),
                )
              : ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    const TrText('Escalation matrix', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    const TrText(
                      'Who to call at each level. A level with no name and no phone is left out. Nothing is made up: the response time stays blank unless you type it.',
                      style: TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                    const SizedBox(height: 10),
                    for (var r = 0; r < _cells.length; r++) ...[
                      Text(_cells[r][0].text, style: const TextStyle(fontWeight: FontWeight.w800)),
                      for (var c = 1; c < cols.length; c++)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: TextField(
                            key: ValueKey('mx-$r-$c'),
                            controller: _cells[r][c],
                            keyboardType: cols[c] == 'Phone' ? TextInputType.phone : (cols[c] == 'Email' ? TextInputType.emailAddress : TextInputType.text),
                            decoration: InputDecoration(labelText: cols[c], isDense: true, filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                          ),
                        ),
                      const SizedBox(height: 12),
                    ],
                    if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_error!, key: const ValueKey('mx-error'), style: const TextStyle(color: Color(0xFFDC2626)))),
                    FilledButton(
                      key: const ValueKey('mx-make'),
                      onPressed: _busy ? null : _make,
                      child: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const TrText('Make the escalation matrix'),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// The rows of a list detail (past work, staff...): one card per row, a box for each column, add and remove a row.
class _RowsSheet extends StatefulWidget {
  const _RowsSheet({required this.title, required this.columns, required this.rows});
  final String title;
  final List<String> columns;
  final List<List<String>> rows;

  @override
  State<_RowsSheet> createState() => _RowsSheetState();
}

class _RowsSheetState extends State<_RowsSheet> {
  late List<List<TextEditingController>> _rows;

  List<TextEditingController> _blank(List<String> from) => [
    for (var i = 0; i < widget.columns.length; i++) TextEditingController(text: i < from.length ? from[i] : ''),
  ];

  @override
  void initState() {
    super.initState();
    _rows = [for (final r in widget.rows) _blank(r)];
  }

  @override
  void dispose() {
    for (final r in _rows) {
      for (final c in r) {
        c.dispose();
      }
    }
    super.dispose();
  }

  void _done() {
    final out = [
      for (final r in _rows) [for (final c in r) c.text.trim()],
    ].where((r) => r.any((c) => c.isNotEmpty)).toList();
    Navigator.pop(context, out);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.9),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Text(widget.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              for (var r = 0; r < _rows.length; r++)
                Container(
                  key: ValueKey('row-$r'),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line)),
                  child: Column(
                    children: [
                      for (var c = 0; c < widget.columns.length; c++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: TextField(
                            key: ValueKey('cell-$r-$c'),
                            controller: _rows[r][c],
                            decoration: InputDecoration(labelText: widget.columns[c], isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                          ),
                        ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          key: ValueKey('row-remove-$r'),
                          onPressed: () => setState(() => _rows.removeAt(r)),
                          child: const TrText('Remove row'),
                        ),
                      ),
                    ],
                  ),
                ),
              OutlinedButton(
                key: const ValueKey('row-add'),
                onPressed: () => setState(() => _rows.add(_blank(const []))),
                child: const TrText('Add a row'),
              ),
              const SizedBox(height: 10),
              FilledButton(key: const ValueKey('rows-done'), onPressed: _done, child: const TrText('Done')),
            ],
          ),
        ),
      ),
    );
  }
}
