import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/fix_flow.dart';
import '../services/api_client.dart';
import '../services/file_open.dart';
import '../theme.dart';
import '../widgets/sky_app_bar.dart';
import 'fix_update_screen.dart' show FileSaver, LeftSheet;

/// Create new bid: a fresh bid drafted by the AI from the tender and the saved papers and details. The work runs on the server (the
/// same as on the website); this page asks for what is missing, shows the drafting's progress and downloads the result.
/// Pops with `true` when the papers must be given as files first - the form then opens again.
class FixNewBidScreen extends StatefulWidget {
  const FixNewBidScreen({
    super.key,
    required this.api,
    this.pollEvery = const Duration(seconds: 3),
    this.save = saveAndOpen,
    this.onOpenSettings,
  });
  final ApiClient api;
  final Duration pollEvery;
  final FileSaver save;

  /// Opens Settings, where the letterhead, signature and seal are added; the page checks again when it closes.
  final Future<void> Function()? onOpenSettings;

  @override
  State<FixNewBidScreen> createState() => _FixNewBidScreenState();
}

class _FixNewBidScreenState extends State<FixNewBidScreen> {
  FixNewBid? _n;
  String? _error;
  bool _busy = false;
  Timer? _timer;
  final _fields = <String, TextEditingController>{};

  @override
  void initState() {
    super.initState();
    _run(widget.api.fixNewBid);
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _message(Object e) => e is ApiException ? e.message : tr('Could not reach the server. Please try again.');

  Future<void> _run(Future<FixNewBid> Function() call) async {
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

  void _take(FixNewBid n) {
    if (!mounted) return;
    if (n.step == 'papers') {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() => _n = n);
    _timer?.cancel();
    if (n.step == 'working') {
      _timer = Timer(widget.pollEvery, () async {
        try {
          _take(await widget.api.fixNewBid());
        } catch (_) {
          _take(n);
        }
      });
    }
  }

  Future<void> _download() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final f = await widget.api.fixNewBidDownload();
      final err = await widget.save(f.name, f.bytes);
      if (err != null && mounted) setState(() => _error = err);
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _fill(FixNewBid n) async {
    final typed = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => LeftSheet(labels: [for (final a in n.ask) a.applies ? '${a.forms.join(', ')} - ${a.condition}' : a.label], applies: [for (final a in n.ask) a.applies]),
    );
    if (typed != null && typed.isNotEmpty) await _run(() => widget.api.fixNewBidLeft(typed));
  }

  Widget _centre(List<Widget> children) => Center(
    child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: children)),
  );

  Widget _note(String text, {Key? key}) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: TrText(text, key: key, style: const TextStyle(color: AppColors.muted, fontSize: 13.5, height: 1.4)),
  );

  Widget _gate(FixNewBid n) {
    for (final f in n.company.keys) {
      _fields.putIfAbsent(f, () => TextEditingController(text: n.values[f] ?? ''));
    }
    return ListView(padding: const EdgeInsets.all(16), children: [
      const TrText('Before a new bid can be created', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      if (n.company.isNotEmpty) ...[
        _note('A new bid is made in your company name. Please fill in your company details (they are checked by us before the new bid is made).', key: const ValueKey('nb-company-note')),
        const SizedBox(height: 10),
        for (final e in n.company.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TextField(
              key: ValueKey('nb-field-${e.key}'),
              controller: _fields[e.key],
              decoration: InputDecoration(labelText: e.value, isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
            ),
          ),
        FilledButton(
          key: const ValueKey('nb-company-save'),
          onPressed: _busy
              ? null
              : () => _run(() => widget.api.fixNewBidCompany({
                    for (final e in n.company.entries) e.key: _fields[e.key]!.text.trim(),
                    for (final e in n.values.entries)
                      if (!n.company.containsKey(e.key)) e.key: e.value,
                  })),
          child: const TrText('Save company details'),
        ),
      ],
      if (n.assets.isNotEmpty) ...[
        const SizedBox(height: 16),
        const TrText('Not added yet:', style: TextStyle(fontWeight: FontWeight.w700)),
        for (final a in n.assets) Padding(padding: const EdgeInsets.only(top: 4), child: Text('- $a', key: ValueKey('nb-asset-$a'))),
        _note('A new bid is printed on your letterhead with your seal and signature. Add them once in Settings, then come back and press Create new bid.'),
        if (widget.onOpenSettings != null) ...[
          const SizedBox(height: 8),
          FilledButton(
            key: const ValueKey('nb-settings'),
            onPressed: _busy
                ? null
                : () async {
                    await widget.onOpenSettings!();
                    if (mounted) _run(widget.api.fixNewBid);
                  },
            child: const TrText('Open Settings'),
          ),
        ],
        const SizedBox(height: 8),
        OutlinedButton(key: const ValueKey('nb-recheck'), onPressed: _busy ? null : () => _run(widget.api.fixNewBid), child: const TrText('I have added them - check again')),
      ],
    ]);
  }

  Widget _body(FixNewBid n) {
    switch (n.step) {
      case 'not_saved':
        return _centre([const TrText('Save your papers and details first.', key: ValueKey('nb-not-saved'))]);
      case 'client':
        return _centre([
          const TrText(
            'This bid is for a client firm. A new bid cannot be created for it yet. Use Update my bid for this bid.',
            key: ValueKey('nb-client'),
            textAlign: TextAlign.center,
          ),
        ]);
      case 'send':
        return _centre([
          const TrText('Your company details and papers are ready. Send them to us for approval. You can create the new bid as soon as they are approved.', key: ValueKey('nb-send-note'), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(key: const ValueKey('nb-send'), onPressed: _busy ? null : () => _run(widget.api.fixNewBidSend), child: const TrText('Send for approval')),
        ]);
      case 'rejected':
        return ListView(padding: const EdgeInsets.all(16), children: [
          const TrText('Your request was not approved.', key: ValueKey('nb-rejected'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          if (n.reason.isNotEmpty) _note('${tr('Reason')}: ${n.reason}', key: const ValueKey('nb-reason')),
          _note('You can correct your company details in Settings and send them again.'),
          const SizedBox(height: 14),
          if (widget.onOpenSettings != null) ...[
            OutlinedButton(
              key: const ValueKey('nb-settings'),
              onPressed: _busy
                  ? null
                  : () async {
                      await widget.onOpenSettings!();
                      if (mounted) _run(widget.api.fixNewBid);
                    },
              child: const TrText('Open Settings'),
            ),
            const SizedBox(height: 8),
          ],
          FilledButton(key: const ValueKey('nb-send'), onPressed: _busy ? null : () => _run(widget.api.fixNewBidSend), child: const TrText('Send again')),
        ]);
      case 'waiting':
        return _centre([
          const TrText('Your company details are with us for approval. You can create the new bid as soon as they are approved.', key: ValueKey('nb-waiting'), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(key: const ValueKey('nb-recheck'), onPressed: _busy ? null : () => _run(widget.api.fixNewBid), child: const TrText('Check again')),
        ]);
      case 'gate':
        return _gate(n);
      case 'ready':
        return ListView(padding: const EdgeInsets.all(16), children: [
          const TrText('Create new bid', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          _note('A fresh bid drafted by the AI from the tender and your saved papers and details. It takes a few minutes. You can close this page; the drafting keeps running.'),
          const SizedBox(height: 14),
          FilledButton(key: const ValueKey('nb-create'), onPressed: _busy ? null : () => _run(widget.api.fixNewBidStart), child: const TrText('Create new bid')),
        ]);
      case 'working':
        final mins = n.elapsed ~/ 60, secs = n.elapsed % 60;
        return _centre([
          const CircularProgressIndicator(key: ValueKey('nb-working')),
          const SizedBox(height: 16),
          Text('${tr('Drafting your new bid...')} $mins:${secs.toString().padLeft(2, '0')}'),
          for (final s in n.steps) Padding(padding: const EdgeInsets.only(top: 4), child: Text(s, style: const TextStyle(color: AppColors.muted, fontSize: 12.5), textAlign: TextAlign.center)),
          _note('This takes a few minutes. You can close this page; the drafting keeps running.'),
        ]);
      case 'error':
        return _centre([
          Text(n.error, key: const ValueKey('nb-failed'), style: const TextStyle(color: Color(0xFFDC2626)), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(key: const ValueKey('nb-again'), onPressed: _busy ? null : () => _run(widget.api.fixNewBidReset), child: const TrText('Try again')),
        ]);
      case 'done':
        return ListView(padding: const EdgeInsets.all(16), children: [
          const TrText('Your new bid is ready', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800), key: ValueKey('nb-done')),
          const SizedBox(height: 14),
          FilledButton(key: const ValueKey('nb-download'), onPressed: _busy ? null : _download, child: const TrText('Download bid document (Word)')),
          if (n.ask.isNotEmpty) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              key: const ValueKey('nb-left'),
              onPressed: _busy ? null : () => _fill(n),
              child: TrText('Fill remaining details ({n})', args: {'n': n.ask.length}),
            ),
            _note('These details are still blank in the documents. Fill them now - nothing is drafted again.'),
          ],
          if (n.byHand.isNotEmpty) _note('By hand, after printing: ${n.byHand.join('; ')}'),
          if (n.notes.isNotEmpty) _note('To look at in the Word file: ${n.notes.join('; ')}'),
          const SizedBox(height: 10),
          TextButton(key: const ValueKey('nb-redo'), onPressed: _busy ? null : () => _run(widget.api.fixNewBidReset), child: const TrText('Create again')),
          _note('Create again drafts everything afresh and replaces this one.'),
        ]);
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = _n;
    return Scaffold(
      appBar: const SkyAppBar(title: TrText('Create new bid')),
      body: _error != null && n == null
          ? _centre([
              Text(_error!, key: const ValueKey('nb-load-error'), style: const TextStyle(color: Color(0xFFDC2626)), textAlign: TextAlign.center),
              TextButton(key: const ValueKey('nb-reload'), onPressed: () => _run(widget.api.fixNewBid), child: const TrText('Try again')),
            ])
          : n == null
          ? const Center(child: CircularProgressIndicator(key: ValueKey('nb-loading')))
          : Column(children: [
              if (_error != null) Padding(padding: const EdgeInsets.all(8), child: Text(_error!, key: const ValueKey('nb-error'), style: const TextStyle(color: Color(0xFFDC2626)))),
              if (_busy && n.step != 'working') const LinearProgressIndicator(),
              Expanded(child: _body(n)),
            ]),
    );
  }
}
