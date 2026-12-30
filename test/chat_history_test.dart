import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tender_agent_mobile/models/chat.dart';
import 'package:tender_agent_mobile/screens/chat_history_screen.dart';
import 'package:tender_agent_mobile/services/api_client.dart';
import 'package:tender_agent_mobile/services/chat_controller.dart';

/// 27 Dec, step 3: History on the phone - one row per tender, open it, tick rows and delete them.
Map<String, dynamic> _msg(String role, String text) => {'role': role, 'text': text, 'tenders': <Object>[]};

class _Api extends ApiClient {
  final deleted = <List<String>>[];
  var gone = <String>{};
  var epoch = 1;

  List<String> get _labels => [
    for (final l in ['search', 'search', '111', '111', '222', '222'])
      if (!gone.contains(l)) l,
  ];

  @override
  Future<ChatSnapshot> chat({required int have, required int epoch}) async {
    final labels = _labels;
    final all = [for (var i = 0; i < labels.length; i++) _msg(i.isEven ? 'user' : 'assistant', 'message of ${labels[i]}')];
    final replace = epoch != this.epoch || have > all.length;
    return ChatSnapshot.fromJson({
      'epoch': this.epoch,
      'replace': replace,
      'total': all.length,
      'messages': replace ? all : all.sublist(have),
      'threads': labels,
      'running': false,
      'label': '',
      'steps': <String>[],
      'queued': 0,
    });
  }

  @override
  Future<List<ChatThreadRow>> chatHistory() async => [
    for (final (label, title, did) in [
      ('222', '[BID NO 222] Security guards', ['Bid documents', 'Word file ready']),
      ('111', '[BID NO 111] Road work', ['Price bid']),
      ('search', 'Find tenders', ['1 search']),
    ])
      if (!gone.contains(label))
        ChatThreadRow.fromJson({'label': label, 'kind': label == 'search' ? 'search' : 'tender', 'title': title, 'did': did, 'when': ''}),
  ];

  @override
  Future<void> chatHistoryDelete(List<String> labels) async {
    deleted.add([...labels]..sort());
    gone.addAll(labels);
    epoch++;
  }
}

Future<(ChatController, _Api)> _open(WidgetTester t) async {
  final api = _Api();
  final chat = ChatController(api: api);
  await chat.refresh();
  await t.pumpWidget(MaterialApp(home: ChatHistoryScreen(chat: chat)));
  await t.pumpAndSettle();
  return (chat, api);
}

void main() {
  testWidgets('one row for each thread', (t) async {
    final (chat, _) = await _open(t);
    expect(find.text('[BID NO 222] Security guards'), findsOneWidget);
    expect(find.text('Bid documents, Word file ready'), findsOneWidget);
    expect(find.text('[BID NO 111] Road work'), findsOneWidget);
    expect(find.text('Find tenders'), findsOneWidget);
    chat.dispose();
  });

  testWidgets('nothing ticked: delete is off', (t) async {
    final (chat, _) = await _open(t);
    expect(t.widget<FilledButton>(find.byKey(const ValueKey('ch-delete'))).onPressed, isNull);
    chat.dispose();
  });

  testWidgets('tick one, delete it after the question', (t) async {
    final (chat, api) = await _open(t);
    expect(chat.messages.length, 6);
    await t.tap(find.byKey(const ValueKey('ch-tick-1')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('ch-delete')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('ch-yes')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('ch-yes')));
    await t.pumpAndSettle();
    expect(api.deleted, [
      ['111'],
    ]);
    expect(find.text('[BID NO 111] Road work'), findsNothing);
    expect(find.text('[BID NO 222] Security guards'), findsOneWidget);
    expect(chat.messages.length, 4); // the chat was read again
    expect(chat.threads, ['search', 'search', '222', '222']);
    chat.dispose();
  });

  testWidgets('cancel deletes nothing', (t) async {
    final (chat, api) = await _open(t);
    await t.tap(find.byKey(const ValueKey('ch-tick-0')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('ch-delete')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('ch-no')));
    await t.pumpAndSettle();
    expect(api.deleted, isEmpty);
    expect(find.text('[BID NO 222] Security guards'), findsOneWidget);
    chat.dispose();
  });

  testWidgets('select all ticks every row, then all are deleted', (t) async {
    final (chat, api) = await _open(t);
    await t.tap(find.byKey(const ValueKey('ch-all')));
    await t.pump();
    for (var n = 0; n < 3; n++) {
      expect(t.widget<Checkbox>(find.byKey(ValueKey('ch-tick-$n'))).value, isTrue);
    }
    await t.tap(find.byKey(const ValueKey('ch-delete')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('ch-yes')));
    await t.pumpAndSettle();
    expect(api.deleted, [
      ['111', '222', 'search'],
    ]);
    expect(find.byKey(const ValueKey('ch-empty')), findsOneWidget);
    expect(chat.messages, isEmpty);
    chat.dispose();
  });

  testWidgets('a tap on a row opens that tender and closes History', (t) async {
    final api = _Api();
    final chat = ChatController(api: api);
    await chat.refresh();
    expect(chat.view.thread, '222'); // the newest work
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(builder: (_) => ChatHistoryScreen(chat: chat)),
              ),
              child: const Text('open history'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open history'));
    await t.pumpAndSettle();
    await t.tap(find.text('[BID NO 111] Road work'));
    await t.pumpAndSettle();
    expect(find.text('open history'), findsOneWidget); // back on the page
    expect(chat.view.thread, '111');
    expect(chat.view.idxs, [2, 3]);
    expect(chat.view.pinned, [0, 1]);
    chat.dispose();
  });

  test('New chat hides what was there and deletes nothing', () async {
    final api = _Api();
    final chat = ChatController(api: api);
    await chat.refresh();
    chat.newChat();
    expect(chat.view.isEmpty, isTrue);
    expect(chat.messages.length, 6);
    expect(api.deleted, isEmpty);
    chat.dispose();
  });

  test('a server that sends no threads: the chat is one list, as before', () async {
    final chat = ChatController(api: _OldApi());
    await chat.refresh();
    expect(chat.threaded, isFalse);
    expect(chat.view.idxs, [0, 1]);
    expect(chat.view.pinned, isEmpty);
    expect(chat.pageOf(chat.view).total, 1);
    chat.dispose();
  });
}

class _OldApi extends ApiClient {
  @override
  Future<ChatSnapshot> chat({required int have, required int epoch}) async => ChatSnapshot.fromJson({
    'epoch': 1,
    'replace': false,
    'total': 2,
    'messages': have == 0 ? [_msg('user', 'hi'), _msg('assistant', 'hello')] : <Object>[],
    'running': false,
    'label': '',
    'steps': <String>[],
    'queued': 0,
  });
}
