import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tender_agent_mobile/l10n/l10n.dart';
import 'package:tender_agent_mobile/models/fix_flow.dart';
import 'package:tender_agent_mobile/screens/fix_form_screen.dart';
import 'package:tender_agent_mobile/services/api_client.dart';

Map<String, dynamic> _form() => {
  'tender': {'ref': 'T-9', 'title': 'Water supply O&M'},
  'client': false,
  'firm': 'Digal Solutions',
  'papers': [
    {'i': 0, 'name': 'PAN card', 'title': 'PAN card', 'state': 'found', 'file': 'pan.pdf'},
    {'i': 1, 'name': 'GST', 'title': 'GST certificate', 'state': 'missing', 'hint': 'Upload it'},
    {'i': 2, 'name': 'Lic', 'title': 'Licence', 'state': 'check', 'file': 'lic.pdf', 'note': 'expired on 11/03/2025'},
    {'i': 3, 'name': 'Aff', 'title': 'Affidavit', 'state': 'made', 'hand_note': 'We prepare this'},
    {'i': 4, 'name': 'Escalation matrix', 'title': 'Escalation matrix', 'state': 'missing', 'matrix': true},
    {'i': 5, 'name': 'Deed (if partnership)', 'title': 'Partnership deed', 'state': 'missing', 'may_na': true},
    {'i': 6, 'name': 'Reg', 'title': 'Registration', 'state': 'found', 'file': 'reg.pdf', 'picked': true, 'new': true},
  ],
  'details': [
    {'i': 0, 'name': 'Bank - Account number', 'label': 'Account number', 'group': 'Bank', 'type': 'text', 'value': '', 'hint': 'Digits only'},
    {'i': 1, 'name': 'Past work', 'label': 'Similar work', 'group': 'Past work', 'type': 'table', 'columns': ['Org'], 'rows': [['NALCO']]},
  ],
  'open_papers': 1,
  'open_details': 2,
  'to_check': 1,
  'alert': '',
};

class FlowApi extends ApiClient {
  FlowApi(this.steps);
  List<Map<String, dynamic>> steps; // what the server answers, in turn; the last one repeats
  final calls = <String>[];
  Map<String, Object>? saved;
  int _n = 0;

  FixFlow _next() {
    final j = steps[_n < steps.length ? _n : steps.length - 1];
    _n++;
    return FixFlow.fromJson(j);
  }

  @override
  Future<FixFlow> fixFlow() async {
    calls.add('flow');
    return _next();
  }

  @override
  Future<FixFlow> fixFlowStart() async {
    calls.add('start');
    return _next();
  }

  @override
  Future<FixFlow> fixFlowFirm(String firm) async {
    calls.add('firm:$firm');
    return _next();
  }

  @override
  Future<FixFlow> fixFlowValues(Map<String, Object> values) async {
    calls.add('values');
    saved = values;
    return _next();
  }

  @override
  Future<List<SavedDoc>> fixSaved() async {
    calls.add('saved-list');
    return [SavedDoc.fromJson({'id': 'd1', 'name': 'gst-2024.pdf'}), SavedDoc.fromJson({'id': 'd2', 'name': 'pan.pdf'})];
  }

  Object? refuse; // an ApiException the next paper action throws

  FixFlow _paper(String call) {
    calls.add(call);
    if (refuse != null) throw refuse!;
    return _next();
  }

  @override
  Future<FixFlow> fixPaperFile(int i, String name, Uint8List data) async => _paper('file:$i:$name:${data.length}');

  @override
  Future<FixFlow> fixPaperSaved(int i, String id) async => _paper('saved:$i:$id');

  @override
  Future<FixFlow> fixPaperNa(int i, bool on) async => _paper('na:$i:$on');

  @override
  Future<FixFlow> fixPaperChange(int i) async => _paper('change:$i');

  @override
  Future<MatrixStart> fixMatrixStart(int i) async {
    calls.add('matrix-start:$i');
    return MatrixStart.fromJson({
      'columns': ['Level', 'Role', 'Name', 'Phone', 'Email', 'Response time'],
      'rows': [
        for (final l in ['Level 1', 'Level 2', 'Level 3', 'Level 4']) [l, 'Role of $l', '', '', '', ''],
      ],
      'phone': '1800',
    });
  }

  List<List<String>>? matrixRows;

  @override
  Future<FixFlow> fixMatrixMake(int i, List<List<String>> rows) async {
    matrixRows = rows;
    return _paper('matrix-make:$i');
  }

  @override
  Future<FixFlow> fixFlowReset() async {
    calls.add('reset');
    return _next();
  }
}

Widget _screen(FlowApi api, {PaperPicker? pick}) => MaterialApp(
  key: UniqueKey(),
  home: FixFormScreen(api: api, pollEvery: const Duration(milliseconds: 10), pick: pick ?? (() async => null)),
);

void main() {
  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(800, 4200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
  }

  testWidgets('start: asks the server to read the bid, waits, then shows the form', (t) async {
    phone(t);
    final api = FlowApi([
      {'step': 'start'},
      {'step': 'working', 'message': 'Reading your bid'},
      {'step': 'form', 'form': _form()},
    ]);
    await t.pumpWidget(_screen(api));
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 20)); // (the spinner never settles, so no pumpAndSettle here)
    }
    expect(api.calls.take(2), ['flow', 'start']);
    expect(find.text('Water supply O&M'), findsOneWidget);
    expect(find.byKey(const ValueKey('fx-open')), findsOneWidget);
    expect(find.text('1 papers and 2 details still to add.'), findsOneWidget);
  });

  testWidgets('the papers show their state', (t) async {
    phone(t);
    await t.pumpWidget(_screen(FlowApi([{'step': 'form', 'form': _form()}])));
    await t.pumpAndSettle();
    expect((t.widget(find.byKey(const ValueKey('paper-state-0'))) as TrText).data, 'Found');
    expect((t.widget(find.byKey(const ValueKey('paper-state-1'))) as TrText).data, 'Missing');
    expect((t.widget(find.byKey(const ValueKey('paper-state-2'))) as TrText).data, 'Please check');
    expect(find.text('expired on 11/03/2025'), findsOneWidget);
    expect(find.text('We prepare this'), findsOneWidget);
  });

  testWidgets('typed details are sent on Save', (t) async {
    phone(t);
    final api = FlowApi([{'step': 'form', 'form': _form()}]);
    await t.pumpWidget(_screen(api));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('detail-Bank - Account number')), '123456789012');
    await t.pump();
    await t.ensureVisible(find.byKey(const ValueKey('fx-save')));
    await t.tap(find.byKey(const ValueKey('fx-save')));
    await t.pumpAndSettle();
    expect(api.saved, {'Bank - Account number': '123456789012'});
    expect(find.byKey(const ValueKey('fx-saved')), findsOneWidget);
  });

  testWidgets('another firm in the bid is asked, and the answer is sent', (t) async {
    phone(t);
    final api = FlowApi([
      {'step': 'firm', 'bid_firm': 'Acme Traders', 'own_firm': 'Digal Solutions'},
      {'step': 'form', 'form': _form()},
    ]);
    await t.pumpWidget(_screen(api));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('fx-firm-text')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('fx-firm-client')));
    await t.pumpAndSettle();
    expect(api.calls, contains('firm:client'));
    expect(find.text('Water supply O&M'), findsOneWidget);
  });

  testWidgets('a failure is shown and Try again starts the work again', (t) async {
    phone(t);
    final api = FlowApi([
      {'step': 'error', 'error': 'The bid could not be read.'},
      {'step': 'form', 'form': _form()},
    ]);
    await t.pumpWidget(_screen(api));
    await t.pumpAndSettle();
    expect(find.text('The bid could not be read.'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('fx-retry')));
    await t.pumpAndSettle();
    expect(api.calls, contains('start'));
    expect(find.text('Water supply O&M'), findsOneWidget);
  });

  testWidgets('Not now asks first, then forgets the progress', (t) async {
    phone(t);
    final api = FlowApi([
      {'step': 'form', 'form': _form()},
      {'step': 'form', 'form': _form()},
    ]);
    await t.pumpWidget(_screen(api));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey('fx-not-now')));
    await t.tap(find.byKey(const ValueKey('fx-not-now')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('reset-no')));
    await t.pumpAndSettle();
    expect(api.calls, isNot(contains('reset')));
    await t.tap(find.byKey(const ValueKey('fx-not-now')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('reset-yes')));
    await t.pumpAndSettle();
    expect(api.calls, contains('reset'));
  });

  testWidgets('a locked or old check says so', (t) async {
    phone(t);
    await t.pumpWidget(_screen(FlowApi([{'step': 'locked'}])));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('fx-locked')), findsOneWidget);
    await t.pumpWidget(_screen(FlowApi([{'step': 'none', 'reason': 'old_report'}])));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('fx-none')), findsOneWidget);
  });

  group('papers', () {
    testWidgets('a found paper shows only Change; its buttons open with it', (t) async {
      phone(t);
      await t.pumpWidget(_screen(FlowApi([{'step': 'form', 'form': _form()}])));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('paper-upload-0'), skipOffstage: false), findsNothing);
      await t.ensureVisible(find.byKey(const ValueKey('paper-more-0')));
      await t.tap(find.byKey(const ValueKey('paper-more-0')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('paper-upload-0'), skipOffstage: false), findsOneWidget);
      expect(find.byKey(const ValueKey('paper-saved-0'), skipOffstage: false), findsOneWidget);
    });

    Future<FlowApi> open(WidgetTester t, {PaperPicker? pick}) async {
      phone(t);
      final api = FlowApi([
        {'step': 'form', 'form': _form()},
        {'step': 'form', 'form': _form()},
      ]);
      await t.pumpWidget(_screen(api, pick: pick));
      await t.pumpAndSettle();
      return api;
    }

    testWidgets('each paper offers only what fits it', (t) async {
      await open(t);
      for (final k in ['paper-upload-1', 'paper-saved-1', 'paper-upload-4', 'paper-create-4', 'paper-na-5', 'paper-change-6']) {
        expect(find.byKey(ValueKey(k), skipOffstage: false), findsOneWidget, reason: k);
      }
      expect(find.byKey(const ValueKey('paper-create-1'), skipOffstage: false), findsNothing); // only the matrix is made here
      expect(find.byKey(const ValueKey('paper-na-1'), skipOffstage: false), findsNothing); // a PAN-like paper cannot be skipped
      expect(find.byKey(const ValueKey('paper-upload-6'), skipOffstage: false), findsNothing); // a chosen file is changed first
      expect(find.byKey(const ValueKey('paper-upload-3'), skipOffstage: false), findsNothing); // we prepare it
    });

    testWidgets('Upload new sends the chosen file for that paper', (t) async {
      final api = await open(t, pick: () async => PickedPaper('gst.pdf', Uint8List.fromList([1, 2, 3])));
      await t.ensureVisible(find.byKey(const ValueKey('paper-upload-1')));
      await t.tap(find.byKey(const ValueKey('paper-upload-1')));
      await t.pumpAndSettle();
      expect(api.calls, contains('file:1:gst.pdf:3'));
    });

    testWidgets('a cancelled file picker sends nothing', (t) async {
      final api = await open(t);
      await t.ensureVisible(find.byKey(const ValueKey('paper-upload-1')));
      await t.tap(find.byKey(const ValueKey('paper-upload-1')));
      await t.pumpAndSettle();
      expect(api.calls.where((c) => c.startsWith('file:')), isEmpty);
    });

    testWidgets('Choose from saved lists the documents and sends the pick', (t) async {
      final api = await open(t);
      await t.ensureVisible(find.byKey(const ValueKey('paper-saved-1')));
      await t.tap(find.byKey(const ValueKey('paper-saved-1')));
      await t.pumpAndSettle();
      expect(find.text('gst-2024.pdf'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('saved-d1')));
      await t.pumpAndSettle();
      expect(api.calls, contains('saved:1:d1'));
    });

    testWidgets('Not applicable and Change call the server', (t) async {
      final api = await open(t);
      await t.ensureVisible(find.byKey(const ValueKey('paper-na-5')));
      await t.tap(find.byKey(const ValueKey('paper-na-5')));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('paper-change-6')));
      await t.tap(find.byKey(const ValueKey('paper-change-6')));
      await t.pumpAndSettle();
      expect(api.calls, containsAllInOrder(['na:5:true', 'change:6']));
    });

    testWidgets('a refusal from the server is shown', (t) async {
      final api = await open(t, pick: () async => PickedPaper('x.exe', Uint8List.fromList([1])));
      api.refuse = ApiException('Please upload a PDF, Word, JPG or PNG file.');
      await t.ensureVisible(find.byKey(const ValueKey('paper-upload-1')));
      await t.tap(find.byKey(const ValueKey('paper-upload-1')));
      await t.pumpAndSettle();
      expect(find.text('Please upload a PDF, Word, JPG or PNG file.'), findsOneWidget);
    });

    testWidgets('Create for me opens the four levels and sends the typed contacts', (t) async {
      final api = await open(t);
      await t.ensureVisible(find.byKey(const ValueKey('paper-create-4')));
      await t.tap(find.byKey(const ValueKey('paper-create-4')));
      await t.pumpAndSettle();
      expect(api.calls, contains('matrix-start:4'));
      expect(find.text('Level 4'), findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('mx-0-2')), 'S Padhan'); // Level 1, Name
      await t.enterText(find.byKey(const ValueKey('mx-0-3')), '8458066713'); // Phone
      await t.ensureVisible(find.byKey(const ValueKey('mx-make')));
      await t.tap(find.byKey(const ValueKey('mx-make')));
      await t.pumpAndSettle();
      expect(api.matrixRows![0].sublist(0, 4), ['Level 1', 'Role of Level 1', 'S Padhan', '8458066713']);
      expect(api.matrixRows!.length, 4);
      expect(find.byKey(const ValueKey('mx-make')), findsNothing); // the sheet closed
    });

    testWidgets('a refused matrix stays open and says why', (t) async {
      final api = await open(t);
      await t.ensureVisible(find.byKey(const ValueKey('paper-create-4')));
      await t.tap(find.byKey(const ValueKey('paper-create-4')));
      await t.pumpAndSettle();
      api.refuse = ApiException('Level 1 needs a name and a phone number.');
      await t.ensureVisible(find.byKey(const ValueKey('mx-make')));
      await t.tap(find.byKey(const ValueKey('mx-make')));
      await t.pumpAndSettle();
      expect(find.text('Level 1 needs a name and a phone number.'), findsOneWidget);
      expect(find.byKey(const ValueKey('mx-make')), findsOneWidget);
    });

    testWidgets('a list is edited row by row and saved with the details', (t) async {
      final api = await open(t);
      await t.ensureVisible(find.byKey(const ValueKey('rows-Past work')));
      await t.tap(find.byKey(const ValueKey('rows-Past work')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('cell-0-0')), findsOneWidget); // NALCO is row 0
      await t.tap(find.byKey(const ValueKey('row-add')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('cell-1-0')), 'MCL');
      await t.ensureVisible(find.byKey(const ValueKey('rows-done')));
      await t.tap(find.byKey(const ValueKey('rows-done')));
      await t.pumpAndSettle();
      expect(find.text('2 rows added.'), findsOneWidget);
      await t.ensureVisible(find.byKey(const ValueKey('fx-save')));
      await t.tap(find.byKey(const ValueKey('fx-save')));
      await t.pumpAndSettle();
      expect(api.saved!['Past work'], [['NALCO'], ['MCL']]);
    });
  });
}
