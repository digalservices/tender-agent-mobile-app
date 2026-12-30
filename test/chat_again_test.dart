import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tender_agent_mobile/l10n/l10n.dart';
import 'package:tender_agent_mobile/models/chat.dart';
import 'package:tender_agent_mobile/models/fix_flow.dart';
import 'package:tender_agent_mobile/screens/fix_form_screen.dart';
import 'package:tender_agent_mobile/services/api_client.dart';

/// 28 Dec: the form shows "Your bid will hold" (the whole bid, made by the server), and a sent form can be opened
/// again from under the bid documents and sent once more.
const _warning = 'The documents of this tender are already drafted.';

Map<String, dynamic> _holds() => {
  'title': 'Your bid will hold',
  'count': '2 letters and forms, 1 paper, 1 missing',
  'parts': [
    {
      'title': 'Letters and forms the AI will write (2)',
      'tone': '',
      'note': 'A form marked "only ..." is left out when it is not your case.',
      'items': ['Covering letter', 'Annexure-V - Joint venture agreement - only if bidding as a joint venture'],
    },
    {
      'title': 'Papers attached (1)',
      'tone': '',
      'note': '',
      'items': ['PAN card - pan.pdf'],
    },
    {
      'title': 'Still missing (1)',
      'tone': 'red',
      'note': '',
      'items': ['GST registration - paper not given'],
    },
  ],
  'last': 'Ref. No.: GEM/2026/B/111',
};

Map<String, dynamic> _form({bool holds = true}) => {
  'tender': {'ref': '111', 'title': 'Road work'},
  'client': false,
  'firm': '',
  'papers': [
    {'i': 0, 'name': 'PAN card', 'title': 'PAN card', 'state': 'found', 'file': 'pan.pdf'},
  ],
  'details': [
    {'i': 0, 'name': 'Reference number for this bid', 'label': 'Reference number for this bid', 'group': 'Reference number', 'type': 'text', 'value': 'GEM/2026/B/111'},
  ],
  'open_papers': 0,
  'open_details': 0,
  'to_check': 0,
  'alert': '',
  'saved': false,
  'done': '',
  if (holds) 'holds': _holds(),
};

class AgainApi extends ApiClient {
  AgainApi({this.sent = false, this.again = false, this.holds = true, this.kind = 'none'});
  final bool sent, again, holds;
  final String kind;
  final calls = <String>[];

  Map<String, dynamic> _state() => {
    'step': 'form',
    'index': 4,
    'sent': sent,
    'again': again,
    'again_warning': again ? _warning : '',
    'again_kind': again ? kind : '',
    'again_words': again ? 'words for $kind' : '',
    'form': _form(holds: holds),
  };

  @override
  Future<FixFlow> fixFlow() async {
    calls.add('flow');
    return FixFlow.fromJson(_state());
  }

  @override
  Future<FixFlow> fixFlowValues(Map<String, Object> values) async {
    calls.add('values');
    return FixFlow.fromJson(_state());
  }

  @override
  Future<FixCheck> fixCheck() async {
    calls.add('check');
    return FixCheck.fromJson({
      'papers': <String, String>{},
      'details': <String, String>{},
      'cautions': <String>[],
      'in_order': true,
      'strict': false,
    });
  }

  @override
  Future<FixFlow> fixSave({bool anyway = false}) async {
    calls.add('send');
    return FixFlow.fromJson({..._state(), 'sent': true});
  }
}

/// A page with one button that opens the form, so the test sees what the form page pops with.
class _Opener extends StatefulWidget {
  const _Opener(this.api, this.again);
  final AgainApi api;
  final bool again;
  @override
  State<_Opener> createState() => _OpenerState();
}

class _OpenerState extends State<_Opener> {
  String result = 'not opened';
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        Text('result: $result', key: const ValueKey('result')),
        TextButton(
          key: const ValueKey('open'),
          onPressed: () async {
            final sent = await Navigator.of(context).push<bool>(
              MaterialPageRoute<bool>(
                builder: (_) => FixFormScreen(api: widget.api, chat: true, again: widget.again, pick: () async => null),
              ),
            );
            setState(() => result = '$sent');
          },
          child: const Text('open'),
        ),
      ],
    ),
  );
}

/// A translated text on the page, found by its English words (whatever language the app shows).
Finder words(String english) => find.byWidgetPredicate((w) => w is TrText && w.data == english);

void main() {
  Future<void> open(WidgetTester t, AgainApi api, {bool again = false}) async {
    t.view.physicalSize = const Size(800, 4200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: _Opener(api, again)));
    await t.tap(find.byKey(const ValueKey('open')));
    await t.pumpAndSettle();
  }

  group('what the server says', () {
    test('the chat says which bid documents have a way back to their form', () {
      final snap = ChatSnapshot.fromJson({
        'epoch': 1,
        'messages': <dynamic>[],
        'again': {'7': 4, 'x': 1},
      });
      expect(snap.again, {7: 4});
    });

    test('an older server sends none', () {
      expect(ChatSnapshot.fromJson({'epoch': 1, 'messages': <dynamic>[]}).again, isEmpty);
      expect(FixForm.fromJson(_form(holds: false)).holds, isNull);
      final flow = FixFlow.fromJson({'step': 'form', 'form': _form(holds: false)});
      expect(flow.again, isFalse);
      expect(flow.againWarning, '');
      expect(flow.againKind, '');
    });

    test('the form carries the whole bid in parts', () {
      final h = FixForm.fromJson(_form()).holds!;
      expect(h.title, 'Your bid will hold');
      expect([for (final p in h.parts) p.title], ['Letters and forms the AI will write (2)', 'Papers attached (1)', 'Still missing (1)']);
      expect(h.parts[2].tone, 'red');
      expect(h.parts[1].items, ['PAN card - pan.pdf']);
      expect(h.last, 'Ref. No.: GEM/2026/B/111');
    });
  });

  testWidgets('the form shows "Your bid will hold" above its button, what is missing in red', (t) async {
    await open(t, AgainApi());
    expect(find.byKey(const ValueKey('fx-holds')), findsOneWidget);
    expect(words('Your bid will hold'), findsOneWidget);
    expect(find.text('Papers attached (1)'), findsOneWidget);
    expect(find.text('\u2022 PAN card - pan.pdf'), findsOneWidget);
    expect(find.text('\u2022 Covering letter'), findsOneWidget);
    expect(find.text('Ref. No.: GEM/2026/B/111'), findsOneWidget);
    final missing = t.widget<Text>(find.byKey(const ValueKey('fx-holds-part-2')));
    expect(missing.data, 'Still missing (1)');
    expect(missing.style?.color, const Color(0xFFDC2626));
    final holdsTop = t.getTopLeft(find.byKey(const ValueKey('fx-holds'))).dy;
    expect(holdsTop, lessThan(t.getTopLeft(find.byKey(const ValueKey('fx-finish'))).dy));
    expect(find.byKey(const ValueKey('fx-again')), findsNothing);
    expect(find.descendant(of: find.byKey(const ValueKey('fx-finish')), matching: words('Create bid documents')), findsOneWidget);
  });

  testWidgets('a server that sends no list: the form is as before', (t) async {
    await open(t, AgainApi(holds: false));
    expect(find.byKey(const ValueKey('fx-holds')), findsNothing);
    expect(find.byKey(const ValueKey('fx-finish')), findsOneWidget);
  });

  testWidgets('a sent form opened the usual way still only says it was sent', (t) async {
    await open(t, AgainApi(sent: true, again: true));
    expect(find.byKey(const ValueKey('fx-chat-sent')), findsOneWidget);
    expect(find.byKey(const ValueKey('fx-finish')), findsNothing);
  });

  testWidgets('opened again: the form is there, with the warning; its button never says "again"', (t) async {
    final api = AgainApi(sent: true, again: true);
    await open(t, api, again: true);
    expect(find.byKey(const ValueKey('fx-chat-sent')), findsNothing);
    expect(find.byKey(const ValueKey('fx-again')), findsOneWidget);
    expect(words(_warning), findsOneWidget);
    expect(find.byKey(const ValueKey('fx-holds')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('fx-finish')), matching: words('Update the papers')), findsOneWidget);
    expect(words('Create bid documents again'), findsNothing);
    expect(t.widget<TrText>(find.byKey(const ValueKey('fx-again-words'))).data, 'words for none');
  });

  testWidgets('only papers changed: "Update the papers"; a detail changed: "Create bid documents"', (t) async {
    await open(t, AgainApi(sent: true, again: true, kind: 'papers'), again: true);
    expect(find.descendant(of: find.byKey(const ValueKey('fx-finish')), matching: words('Update the papers')), findsOneWidget);
    expect(words('words for papers'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await open(t, AgainApi(sent: true, again: true, kind: 'create'), again: true);
    expect(find.descendant(of: find.byKey(const ValueKey('fx-finish')), matching: words('Create bid documents')), findsOneWidget);
    expect(words('words for create'), findsOneWidget);
  });

  testWidgets('opened again and created: it is sent once more and the page closes with true', (t) async {
    final api = AgainApi(sent: true, again: true);
    await open(t, api, again: true);
    await t.tap(find.byKey(const ValueKey('fx-finish')));
    await t.pumpAndSettle();
    expect(api.calls.last, 'send');
    expect(find.text('result: true'), findsOneWidget);
  });

  testWidgets('opened again and closed: nothing is sent', (t) async {
    final api = AgainApi(sent: true, again: true);
    await open(t, api, again: true);
    await t.binding.handlePopRoute(); // (the phone's back button)
    await t.pumpAndSettle();
    expect(api.calls.contains('send'), isFalse);
    expect(find.text('result: null'), findsOneWidget);
  });

  testWidgets('the server does not allow it (older documents): the form says it was sent', (t) async {
    await open(t, AgainApi(sent: true));
    expect(find.byKey(const ValueKey('fx-chat-sent')), findsOneWidget);
    expect(find.byKey(const ValueKey('fx-again')), findsNothing);
  });
}
