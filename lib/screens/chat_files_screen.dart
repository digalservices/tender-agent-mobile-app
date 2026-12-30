import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/fix_flow.dart';
import '../services/api_client.dart';
import '../services/file_open.dart';
import '../theme.dart';
import '../widgets/sky_app_bar.dart';
import 'fix_update_screen.dart' show FileSaver;

/// The bid documents of a chat message as separate PDF files - one for each upload box of the portal, each checked
/// against the two limits (size in MB, pages). The boxes are the tender's own when its bid document names them; a paper
/// can be moved to another box. "Prepare" makes the files on the server and lists each with its size and pages; then the
/// zip is downloaded. (The one Word file stays the chat's own "Download as Word" button.)
class ChatFilesScreen extends StatefulWidget {
  const ChatFilesScreen({super.key, required this.api, required this.index, this.save = saveAndOpen});
  final ApiClient api;

  /// The chat message that holds the drafted bid documents.
  final int index;
  final FileSaver save;

  @override
  State<ChatFilesScreen> createState() => _ChatFilesScreenState();
}

class _ChatFilesScreenState extends State<ChatFilesScreen> {
  NewBidFiles? _files;
  NewBidFilesMade? _made; // the files last prepared (null after any change: prepare again)
  String? _error;
  bool _busy = false;
  final _mb = TextEditingController(), _pages = TextEditingController();

  @override
  void initState() {
    super.initState();
    _run(() => widget.api.chatFiles(widget.index));
  }

  @override
  void dispose() {
    _mb.dispose();
    _pages.dispose();
    super.dispose();
  }

  String _message(Object e) => e is ApiException ? e.message : tr('Could not reach the server. Please try again.');

  void _take(NewBidFiles f) {
    if (!mounted) return;
    if (_mb.text.trim().isEmpty) _mb.text = '${f.mb}';
    if (_pages.text.trim().isEmpty) _pages.text = '${f.pages}';
    setState(() => _files = f);
  }

  Future<void> _run(Future<NewBidFiles> Function() call) async {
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

  /// A paper moved to another box: kept on the server; the files must be prepared again.
  Future<void> _move(NewBidFiles f, NewBidPaper paper, String box) async {
    setState(() => _made = null);
    await _run(
      () => widget.api.chatFilesSet(widget.index, {
        'placing': {for (final p in f.papers) p.id: p.id == paper.id ? box : p.box},
      }),
    );
  }

  Future<void> _prepare(NewBidFiles f) async {
    final mb = int.tryParse(_mb.text.trim()), pages = int.tryParse(_pages.text.trim());
    if (mb == null || mb < 1 || pages == null || pages < 1) {
      setState(() => _error = tr('Type the two limits as numbers.'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _made = null;
    });
    try {
      if (mb != f.mb || pages != f.pages) _take(await widget.api.chatFilesSet(widget.index, {'mb': mb, 'pages': pages}));
      final made = await widget.api.chatFilesPrepare(widget.index);
      if (mounted) setState(() => _made = made);
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _download() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final file = await widget.api.chatFilesDownload(widget.index);
      final err = await widget.save(file.name, file.bytes);
      if (err != null && mounted) setState(() => _error = err);
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _note(String text, {Key? key, Map<String, Object?>? args}) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: TrText(text, key: key, args: args, style: const TextStyle(color: AppColors.muted, fontSize: 13.5, height: 1.4)),
  );

  InputDecoration _box(String label) =>
      InputDecoration(labelText: tr(label), isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)));

  Widget _body(NewBidFiles f) {
    final keys = f.slots.keys.toList();
    final made = _made;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        f.boxes.isEmpty
            ? _note(
                'One PDF for each upload box of the portal, in one zip. This tender does not list its boxes, so the usual ones are used.',
                key: const ValueKey('cf-usual'),
              )
            : _note(
                'One PDF for each upload box of this tender, in one zip. The boxes: {boxes}.',
                args: {'boxes': f.boxes.join(', ')},
                key: const ValueKey('cf-boxes'),
              ),
        // the limit for ONE file: the portal's rule the files are made to fit, in the server's words
        if (f.rule.isNotEmpty) _note(f.rule, key: const ValueKey('cf-rule')),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('cf-mb'),
                controller: _mb,
                keyboardType: TextInputType.number,
                decoration: _box('Your own limit: size of one file (MB)'),
                onChanged: (_) {
                  if (_made != null) setState(() => _made = null);
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                key: const ValueKey('cf-pages'),
                controller: _pages,
                keyboardType: TextInputType.number,
                decoration: _box('Your own limit: pages in one file'),
                onChanged: (_) {
                  if (_made != null) setState(() => _made = null);
                },
              ),
            ),
          ],
        ),
        if (f.papers.isNotEmpty)
          ExpansionTile(
            key: const ValueKey('cf-papers'),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 8),
            title: const TrText('Which paper goes in which box'),
            children: [
              for (var i = 0; i < f.papers.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(f.papers[i].title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      DropdownButton<String>(
                        key: ValueKey('cf-box-$i'),
                        isExpanded: true,
                        value: keys.contains(f.papers[i].box) ? f.papers[i].box : null,
                        items: [
                          for (final k in keys) DropdownMenuItem<String>(value: k, child: Text(f.slots[k] ?? k, overflow: TextOverflow.ellipsis)),
                        ],
                        onChanged: _busy
                            ? null
                            : (k) {
                                if (k == null || k == f.papers[i].box) return;
                                _move(f, f.papers[i], k);
                              },
                      ),
                    ],
                  ),
                ),
              if (f.letters.isNotEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TrText(
                    'Your letters and declarations go first in: {box}.',
                    args: {'box': f.letters},
                    style: const TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 10),
        FilledButton(
          key: const ValueKey('cf-prepare'),
          onPressed: _busy ? null : () => _prepare(f),
          child: _busy && made == null
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const TrText('Prepare the separate files'),
        ),
        if (made == null) _note('Each file is checked against the limit before you download.'),
        if (made != null) ...[
          const SizedBox(height: 8),
          for (var i = 0; i < made.rows.length; i++)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                made.rows[i].line,
                key: ValueKey('cf-row-$i'),
                style: TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: !made.rows[i].ok || made.rows[i].empty
                      ? const Color(0xFFDC2626)
                      : made.rows[i].note.isNotEmpty
                      ? const Color(0xFFB45309)
                      : const Color(0xFF15803D),
                ),
              ),
            ),
          if (!made.ok)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: TrText(
                'A file is over the limit. Raise the limit if the portal allows more, or save that paper as smaller files.',
                key: ValueKey('cf-over'),
                style: TextStyle(color: Color(0xFFDC2626)),
              ),
            ),
          if (!made.lettersPdf)
            _note(
              'The letters could not be made a PDF: they are given as a Word file. Open it, save it as PDF, then upload it.',
              key: const ValueKey('cf-word'),
            ),
          const SizedBox(height: 10),
          FilledButton(
            key: const ValueKey('cf-download'),
            onPressed: _busy ? null : _download,
            child: const TrText('Download the separate files (zip)'),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final f = _files;
    return Scaffold(
      appBar: const SkyAppBar(title: TrText('Separate files for the portal')),
      body: f == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator(key: ValueKey('cf-loading'))
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(_error!, key: const ValueKey('cf-load-error'), style: const TextStyle(color: Color(0xFFDC2626))),
                    ),
            )
          : Column(
              children: [
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(_error!, key: const ValueKey('cf-error'), style: const TextStyle(color: Color(0xFFDC2626))),
                  ),
                Expanded(child: _body(f)),
              ],
            ),
    );
  }
}
