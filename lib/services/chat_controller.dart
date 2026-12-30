import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:open_filex/open_filex.dart';

import '../models/chat.dart';
import 'api_client.dart';
import 'chat_view.dart';
import '../l10n/lang.dart';

/// The AI Analysis conversation. The AI runs on the server; this sends requests and polls for the steps
/// and the answer, so a long job survives the phone sleeping or the tab changing.
class ChatController extends ChangeNotifier {
  /// [api]: only tests give one; the app uses the real server.
  ChatController({ApiClient? api}) : _api = api ?? ApiClient();

  final ApiClient _api;

  List<ChatMessage> messages = [];
  List<ChatSuggestion> suggestions = [];
  bool loaded = false;
  bool running = false;
  bool aiReady = true;
  String label = '';
  List<String> steps = [];
  int queued = 0;
  String? error;

  /// Ticked tender refs per message index.
  final Map<int, Set<String>> selected = {};

  // ---- the chat tender by tender (see chat_view.dart)

  /// The thread of every message, as the server says it. Not as long as [messages] (an older server): the chat is
  /// shown as one list, as before.
  List<String> threads = [];

  /// "Open the form again": {the place of bid documents: the place of their form}, as the server says it.
  Map<int, int> again = {};

  String _opened = ''; // the thread picked in History ...
  int _openedAt = -1; // ... and how many messages the chat had then: a new message makes the page follow the work again
  int _fresh = 0; // "New chat" / a new search: messages before this place are not shown (they are in History)
  String _pageOf = ''; // the page turned to: its thread, ...
  int _pageSize = -1; // ... that thread's length then, ...
  int? _page; // ... and the page's number (null: the newest)

  bool get threaded => threads.length == messages.length && messages.isNotEmpty;

  /// What the page shows now. Without threads from the server: every message, in one list.
  ChatView get view {
    if (!threaded) {
      return ChatView(const [], '', [for (var i = 0; i < messages.length; i++) i]);
    }
    final opened = _openedAt == messages.length ? _opened : '';
    return chatView(threads, [for (final m in messages) m.isUser], opened: opened, fresh: _fresh);
  }

  /// The page of the shown thread (the newest, unless the user turned to another one of this thread at this length).
  ChatPage pageOf(ChatView v) {
    if (!threaded) return ChatPage(v.idxs, 1, 1);
    final kept = _pageOf == v.thread && _pageSize == v.idxs.length ? _page : null;
    return chatPage(v.idxs, kept);
  }

  void turnPage(ChatView v, int number) {
    _pageOf = v.thread;
    _pageSize = v.idxs.length;
    _page = number;
    notifyListeners();
  }

  /// A thread picked in History: shown whole, on its newest page, until the chat gets a new message.
  void openThread(String label) {
    _opened = label;
    _openedAt = messages.length;
    if (label != searchThread) _fresh = 0;
    _page = null;
    notifyListeners();
  }

  /// "New chat": the page starts empty. Nothing is deleted - what was there is in History.
  void newChat() {
    _fresh = messages.length;
    _opened = '';
    _page = null;
    selected.clear();
    notifyListeners();
  }

  Future<List<ChatThreadRow>> history() => _api.chatHistory();

  /// History, "Delete": the ticked threads are deleted on the server and the chat is read again.
  Future<String?> deleteThreads(List<String> labels) async {
    try {
      await _api.chatHistoryDelete(labels);
      selected.clear();
      sentForms.clear();
      _fresh = 0;
      _opened = '';
      _page = null;
      await _poll();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return '$e';
    }
  }

  int _epoch = 0;
  Timer? _timer;
  bool _polling = false;
  bool _disposed = false;

  /// First load (and a refresh when the tab opens again).
  Future<void> refresh() => _poll();

  Future<void> _poll() async {
    if (_polling || _disposed) return;
    _polling = true;
    try {
      final snap = await _api.chat(have: messages.length, epoch: _epoch);
      if (snap.replace) {
        messages = [...snap.messages];
        selected.clear();
        sentForms.clear();
        _fresh = 0;
        _opened = '';
        _page = null;
      } else {
        messages = [...messages, ...snap.messages];
      }
      threads = snap.threads;
      again = snap.again;
      _epoch = snap.epoch;
      running = snap.running;
      label = snap.label;
      steps = snap.steps;
      queued = snap.queued;
      aiReady = snap.aiReady;
      suggestions = snap.suggestions;
      loaded = true;
      error = null;
    } on ApiException catch (e) {
      error = e.message;
    } catch (e) {
      error = tr('Could not load the chat: {e}', {'e': e});
    } finally {
      _polling = false;
    }
    _schedule();
    if (!_disposed) notifyListeners();
  }

  void _schedule() {
    _timer?.cancel();
    // Poll only while the AI is working (or after a request that may not have started yet).
    if (running && !_disposed) {
      _timer = Timer(const Duration(seconds: 2), _poll);
    }
  }

  Future<String?> _act(Future<void> Function() action) async {
    try {
      await action();
      running = true; // optimistic, until the next poll says otherwise
      label = label.isEmpty ? 'Working...' : label;
      notifyListeners();
      await _poll();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return '$e';
    }
  }

  Future<String?> ask(String text) => _act(() => _api.chatAsk(text: text));

  /// A new search: the page starts empty for it (the earlier search and the tenders' chats are in History).
  Future<String?> findBest() {
    newChat();
    return _act(() => _api.chatAsk(best: true));
  }

  /// "Want to bid on this tender?" on the Dashboard (30 Dec): the tender is put into the chat by the server, with what
  /// the bidder needs; here it is ticked, and its own thread is opened whole, so what was already done for this
  /// tender shows above it and the bid buttons are ready. No AI is used. Null when it worked, else what to say.
  Future<String?> pick(String id) async {
    try {
      final (index, ref) = await _api.chatPick(id);
      await _poll();
      if (index >= 0 && index < messages.length) {
        selected
          ..clear()
          ..[index] = {ref};
      }
      if (threaded) openThread(ref);
      if (!_disposed) notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return tr('Could not open the tender: {e}', {'e': e});
    }
  }

  Future<String?> bid(String job, int index) {
    final refs = (selected[index] ?? {}).toList();
    // The ticks stay after a job starts (the user unticks them, or taps the X on the selection bar).
    // Bid documents: this app shows the bidder's form first, so the server makes the form and drafts after it is sent.
    return _act(() => _api.chatBid(job, index, refs, form: job == 'docs'));
  }

  /// The server calls of this chat, for the pages opened from it (the files of a drafted bid).
  ApiClient get api => _api;

  /// The forms sent from this phone since the chat was loaded (a message already here is not read again, so its
  /// "sent" would stay false): message index.
  final sentForms = <int>{};

  /// The form under message [index] was sent: the drafting runs now, so the chat is read again until it is done.
  Future<void> formSent(int index) async {
    sentForms.add(index);
    running = true;
    label = label.isEmpty ? 'Working...' : label;
    notifyListeners();
    await _poll();
  }

  /// The form under message [index] was opened and closed without sending. Its message is read again from the
  /// server, which writes the list of what is still needed as the form stands now (a paper given in the form
  /// no longer shows as missing). A failure changes nothing: the old words stay.
  Future<void> formChanged(int index) async {
    if (_polling || _disposed || index < 0 || index >= messages.length) return;
    _polling = true;
    try {
      final snap = await _api.chat(have: index, epoch: _epoch);
      if (!snap.replace && snap.messages.isNotEmpty && index < messages.length) {
        messages = [...messages.take(index), ...snap.messages];
        threads = snap.threads;
        again = snap.again;
        running = snap.running;
        label = snap.label;
        steps = snap.steps;
        queued = snap.queued;
      }
    } catch (_) {
      // (the chat is as it was)
    } finally {
      _polling = false;
    }
    _schedule();
    if (!_disposed) notifyListeners();
  }

  /// The message count when "Cancel" was tapped on a warning, so its buttons stay hidden.
  int dismissedAt = -1;

  /// Whether the newest message is a warning that still waits for "Run anyway" / "Cancel".
  bool get awaitingConfirm =>
      !running &&
      messages.isNotEmpty &&
      messages.last.confirm != null &&
      dismissedAt != messages.length;

  void cancelConfirm() {
    dismissedAt = messages.length;
    notifyListeners();
  }

  /// "Run anyway" after a warning: runs the held job without the check.
  Future<String?> runAnyway(ChatMessage held) {
    final c = held.confirm;
    if (c == null || c['index'] is! int) {
      return Future.value('That warning is too old - pick the tender again.');
    }
    return _act(
      () => _api.chatBid('${c['job']}', c['index'] as int, [
        '${c['ref']}',
      ], force: true, form: '${c['job']}' == 'docs'),
    );
  }

  Future<String?> stopQueue() async {
    try {
      await _api.chatStop();
      await _poll();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<String?> clear() async {
    try {
      await _api.chatClear();
      messages = [];
      selected.clear();
      await _poll();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  /// Unticks every tender (the close button on the "N tenders selected" bar).
  void clearSelection() {
    selected.clear();
    notifyListeners();
  }

  /// ONE tender is chosen at a time (29 Dec): a new tick takes the place of the one before it, in this answer and
  /// in every other; tapping the ticked tender unticks it. (It was any number of ticks, and a bid was drafted for
  /// each - the bidder works on one tender at a time.)
  void toggle(int index, String ref, bool on) {
    selected.clear();
    if (on) selected[index] = {ref};
    notifyListeners();
  }

  /// Builds the Word / Excel file on the server, saves it and opens it. Returns (error, note about enclosures).
  /// With [pdf]: the bid documents as PDF in place of Word.
  Future<(String?, String?)> download(int index, {bool pdf = false}) async {
    try {
      final file = await _api.chatExport(index, pdf: pdf);
      final path =
          '${Directory.systemTemp.path}/${file.name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '-')}';
      await File(path).writeAsBytes(file.bytes, flush: true);
      final result = await OpenFilex.open(path);
      final notes = [
        if (file.attached.isNotEmpty)
          tr('Attached: {files}.', {'files': file.attached.join(', ')}),
        if (file.missing.isNotEmpty)
          tr('Not in your saved documents - attach before submitting: {files}.', {
            'files': file.missing.join(', '),
          }),
      ].join('\n');
      if (result.type != ResultType.done) {
        return (
          tr('Saved as {name}, but no app was found to open it. ({message})', {'name': file.name, 'message': result.message}),
          notes,
        );
      }
      return (null, notes.isEmpty ? null : notes);
    } on ApiException catch (e) {
      return (e.message, null);
    } catch (e) {
      return (tr('Could not open the file: {e}', {'e': e}), null);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
