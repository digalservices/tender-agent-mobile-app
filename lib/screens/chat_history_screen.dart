import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/chat.dart';
import '../services/chat_controller.dart';
import '../widgets/sky_app_bar.dart';

/// "History" of the AI Analysis chat: one row for each tender worked on (and one for the general questions, one for
/// the searches). A row opens that tender's chat; the ticked rows can be deleted - "Select all" ticks every row.
/// Deleting removes the messages and the files made in them, never the saved tenders, the profile or the documents.
class ChatHistoryScreen extends StatefulWidget {
  const ChatHistoryScreen({super.key, required this.chat});
  final ChatController chat;

  @override
  State<ChatHistoryScreen> createState() => _ChatHistoryScreenState();
}

class _ChatHistoryScreenState extends State<ChatHistoryScreen> {
  List<ChatThreadRow>? _rows;
  String? _error;
  bool _busy = false;
  final _ticked = <String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await widget.chat.history();
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _error = null;
        _ticked.removeWhere((label) => !rows.any((r) => r.label == label));
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    }
  }

  void _open(ChatThreadRow row) {
    widget.chat.openThread(row.label);
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final rows = _rows ?? const <ChatThreadRow>[];
    final names = [for (final r in rows) if (_ticked.contains(r.label)) r.title];
    if (names.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: TrText('Delete {n} chat(s)?', args: {'n': names.length}),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(names.join('\n')),
            const SizedBox(height: 12),
            const TrText(
              'Their messages and the files made in them are removed. This cannot be undone. '
              'Saved tenders, your company profile and your saved documents are not touched.',
            ),
          ],
        ),
        actions: [
          TextButton(
            key: const ValueKey('ch-no'),
            onPressed: () => Navigator.pop(c, false),
            child: const TrText('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('ch-yes'),
            onPressed: () => Navigator.pop(c, true),
            child: const TrText('Yes, delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    final err = await widget.chat.deleteThreads(_ticked.toList());
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (err == null) _ticked.clear();
    });
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: Colors.red.shade700),
      );
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    final locked = _busy || widget.chat.running;
    Widget body;
    if (rows == null) {
      body = Center(
        child: _error == null
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    TextButton(onPressed: _load, child: const TrText('Retry')),
                  ],
                ),
              ),
      );
    } else if (rows.isEmpty) {
      body = const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: TrText(
            'Nothing yet. A tender you work on shows here, with everything that was made for it.',
            key: ValueKey('ch-empty'),
          ),
        ),
      );
    } else {
      final all = _ticked.length == rows.length;
      body = Column(
        children: [
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: rows.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (_, n) {
                final r = rows[n];
                final about = [if (r.did.isNotEmpty) r.did.join(', '), if (r.when.isNotEmpty) r.when].join(' - ');
                return ListTile(
                  key: ValueKey('ch-row-$n'),
                  leading: Checkbox(
                    key: ValueKey('ch-tick-$n'),
                    value: _ticked.contains(r.label),
                    onChanged: locked
                        ? null
                        : (on) => setState(() {
                            if (on == true) {
                              _ticked.add(r.label);
                            } else {
                              _ticked.remove(r.label);
                            }
                          }),
                  ),
                  title: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: about.isEmpty ? null : Text(about),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: locked ? null : () => _open(r),
                );
              },
            ),
          ),
          if (widget.chat.running)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: TrText(
                'The AI is working: opening and deleting are switched off until it has finished.',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
              child: Row(
                children: [
                  OutlinedButton.icon(
                    key: const ValueKey('ch-all'),
                    onPressed: locked
                        ? null
                        : () => setState(() {
                            if (all) {
                              _ticked.clear();
                            } else {
                              _ticked.addAll([for (final r in rows) r.label]);
                            }
                          }),
                    icon: const Icon(Icons.checklist, size: 18),
                    label: TrText(all ? 'Clear ticks' : 'Select all'),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    key: const ValueKey('ch-delete'),
                    onPressed: locked || _ticked.isEmpty ? null : _delete,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: TrText('Delete ({n})', args: {'n': _ticked.length}),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return Scaffold(
      appBar: const SkyAppBar(title: TrText('History')),
      body: body,
    );
  }
}
