import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tender_agent_mobile/l10n/l10n.dart';
import 'package:tender_agent_mobile/models/fix_flow.dart';
import 'package:tender_agent_mobile/screens/fix_form_screen.dart';
import 'package:tender_agent_mobile/services/api_client.dart';

/// The form of a "Create bid documents" message in the chat: the same form screen as Fix issues, with `chat: true`.
Map<String, dynamic> _form() => {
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
};

Map<String, dynamic> _state({bool sent = false}) => {'step': 'form', 'index': 4, 'sent': sent, 'form': _form()};

class ChatApi extends ApiClient {
  ChatApi({this.inOrder = true, this.opensSent = false});
  final bool inOrder, opensSent;
  final calls = <String>[];

  @override
  Future<FixFlow> fixFlow() async {
    calls.add('flow');
    return FixFlow.fromJson(_state(sent: opensSent));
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
      'papers': inOrder ? <String, String>{} : {'GST': 'not attached'},
      'details': <String, String>{},
      'cautions': <String>[],
      'in_order': inOrder,
      'strict': false,
    });
  }

  @override
  Future<FixFlow> fixSave({bool anyway = false}) async {
    calls.add('send:$anyway');
    return FixFlow.fromJson(_state(sent: true));
  }
}

/// A page with one button that opens the form, so the test sees what the form page pops with.
class _Opener extends StatefulWidget {
  const _Opener(this.api);
  final ChatApi api;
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
              MaterialPageRoute<bool>(builder: (_) => FixFormScreen(api: widget.api, chat: true, pick: () async => null)),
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
  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(800, 4200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
  }

  Future<void> open(WidgetTester t, ChatApi api) async {
    phone(t);
    await t.pumpWidget(MaterialApp(home: _Opener(api)));
    await t.tap(find.byKey(const ValueKey('open')));
    await t.pumpAndSettle();
  }

  testWidgets('the chat form: its own title and button, and nothing of Fix issues', (t) async {
    await open(t, ChatApi());
    expect(words('Bid documents - your form'), findsOneWidget);
    expect(words('Fix issues'), findsNothing);
    expect(find.text('Road work'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('fx-finish')), matching: words('Create bid documents')), findsOneWidget);
    expect(find.byKey(const ValueKey('fx-not-now')), findsNothing);
    expect(find.byKey(const ValueKey('fx-update')), findsNothing);
    expect(find.byKey(const ValueKey('fx-create')), findsNothing);
  });

  testWidgets('a form in order is sent and the page closes with true', (t) async {
    final api = ChatApi();
    await open(t, api);
    await t.tap(find.byKey(const ValueKey('fx-finish')));
    await t.pumpAndSettle();
    expect(api.calls.contains('check'), isTrue);
    expect(api.calls.last, 'send:false');
    expect(find.text('result: true'), findsOneWidget);
    expect(find.byKey(const ValueKey('fx-finish')), findsNothing);
  });

  testWidgets('what is wrong is shown first; "Create anyway" sends it', (t) async {
    final api = ChatApi(inOrder: false);
    await open(t, api);
    await t.tap(find.byKey(const ValueKey('fx-finish')));
    await t.pumpAndSettle();
    expect(find.text('GST: not attached'), findsOneWidget);
    expect(words('Create anyway'), findsOneWidget);
    expect(api.calls.where((c) => c.startsWith('send')), isEmpty);
    await t.tap(find.byKey(const ValueKey('check-anyway')));
    await t.pumpAndSettle();
    expect(api.calls.last, 'send:true');
    expect(find.text('result: true'), findsOneWidget);
  });

  testWidgets('"Back to the form" sends nothing and the form stays open', (t) async {
    final api = ChatApi(inOrder: false);
    await open(t, api);
    await t.tap(find.byKey(const ValueKey('fx-finish')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('check-back')));
    await t.pumpAndSettle();
    expect(api.calls.where((c) => c.startsWith('send')), isEmpty);
    expect(find.byKey(const ValueKey('fx-finish')), findsOneWidget);
    expect(find.text('result: not opened'), findsNothing); // (the opener is covered by the form page)
  });

  testWidgets('going back keeps what was typed, sends nothing, and closes the form', (t) async {
    final api = ChatApi();
    await open(t, api);
    await t.enterText(find.byKey(const ValueKey('detail-Reference number for this bid')), 'DS/MTSS/TE/26-27/1249');
    await t.binding.handlePopRoute(); // (the phone's back button)
    await t.pumpAndSettle();
    expect(api.calls, ['flow', 'values']);
    expect(find.text('result: null'), findsOneWidget);
  });

  testWidgets('a form that was already sent says so and offers the way back', (t) async {
    await open(t, ChatApi(opensSent: true));
    expect(find.byKey(const ValueKey('fx-chat-sent')), findsOneWidget);
    expect(find.byKey(const ValueKey('fx-finish')), findsNothing);
    await t.tap(find.byKey(const ValueKey('fx-chat-back')));
    await t.pumpAndSettle();
    expect(find.text('result: null'), findsOneWidget);
  });
}
