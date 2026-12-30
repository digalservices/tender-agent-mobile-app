import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tender_agent_mobile/l10n/l10n.dart';
import 'package:tender_agent_mobile/models/fix_flow.dart';
import 'package:tender_agent_mobile/screens/fix_form_screen.dart';
import 'package:tender_agent_mobile/services/api_client.dart';
import 'package:tender_agent_mobile/services/document_service.dart';
import 'package:tender_agent_mobile/services/paper_view.dart';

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
  Future<FixFlow> fixFlowAskFirm() async {
    calls.add('ask-firm');
    return _next();
  }

  @override
  Future<FixFlow> fixFlowValues(Map<String, Object> values) async {
    calls.add('values');
    saved = values;
    return _next();
  }

  List<String>? worksTicked; // the work orders last sent

  @override
  Future<FixFlow> fixWorks(List<String> names) async {
    calls.add('works');
    worksTicked = names;
    return _next();
  }

  List<String>? ticked; // the extra papers last sent

  @override
  Future<FixFlow> fixExtra(List<String> names) async {
    calls.add('extra');
    ticked = names;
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
  Future<FixFlow> fixEmd(String choice) async {
    calls.add('emd:$choice');
    return _next();
  }

  @override
  Future<FixFlow> fixFlowReset() async {
    calls.add('reset');
    return _next();
  }
}

/// The form of a tender that asks for an EMD, as the server sends it once [choice] ('exempt', 'paid' or '') is made.
Map<String, dynamic> _emdForm(String choice, {String wrong = '', bool allowed = true}) {
  final base = _form();
  return {
    ...base,
    'papers': [
      ...(base['papers'] as List),
      {'i': 7, 'name': 'EMD exemption', 'title': 'EMD exemption certificate', 'state': 'found', 'file': 'NSIC.pdf', 'emd': 'exempt', 'may_na': true},
      {'i': 8, 'name': 'EMD proof', 'title': 'EMD payment proof', 'state': 'missing', 'emd': 'paid', 'may_na': true},
    ],
    'details': [
      ...(base['details'] as List),
      {
        'i': 2,
        'name': 'EMD - how it is covered',
        'label': 'EMD - how it is covered',
        'group': 'EMD and tender fee',
        'type': 'text',
        'value': choice == 'exempt' ? 'Exemption claimed' : (choice == 'paid' ? 'Paid' : ''),
        'options': allowed ? ['Exemption claimed', 'Paid'] : ['Paid'],
        'emd': true,
      },
      {'i': 3, 'name': 'EMD payment reference', 'label': 'EMD payment reference', 'group': 'EMD and tender fee', 'type': 'text', 'value': '', 'emd': true},
    ],
    'emd': {
      'message': 'This tender asks for an EMD of Rs. 60,000.',
      'amount': 'Rs. 60,000',
      'choice': choice,
      'wrong': wrong,
      'allowed': allowed,
      'certificate': 'EMD exemption',
      'proof': 'EMD proof',
    },
  };
}

Widget _screen(FlowApi api, {PaperPicker? pick, PaperViewer? view}) => MaterialApp(
  key: UniqueKey(),
  home: FixFormScreen(
    api: api,
    pollEvery: const Duration(milliseconds: 10),
    pick: pick ?? (() async => null),
    view: view ?? ((_) async => null),
  ),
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

  testWidgets('a paper to check says the problem and what to do', (t) async {
    phone(t);
    final form = _form();
    (form['papers'] as List)[2] = {
      'i': 2, 'name': 'Lic', 'title': 'Licence', 'state': 'check', 'file': 'lic.pdf', 'note': 'expired on 11/03/2025',
      'problem': 'Expired on 11/03/2025.', 'todo': 'Upload the right paper. If you leave it, this file is attached as it is.',
    };
    await t.pumpWidget(_screen(FlowApi([{'step': 'form', 'form': form}])));
    await t.pumpAndSettle();
    final problem = t.widget<TrText>(find.byKey(const ValueKey('paper-problem-2')));
    expect(problem.data, 'Problem: {why}');
    expect(problem.args, {'why': 'Expired on 11/03/2025.'});
    final todo = t.widget<TrText>(find.byKey(const ValueKey('paper-todo-2')));
    expect(todo.args, {'how': 'Upload the right paper. If you leave it, this file is attached as it is.'});
    expect(find.text('expired on 11/03/2025'), findsNothing); // (the old single line is not shown beside them)
    expect(find.byKey(const ValueKey('paper-problem-0')), findsNothing); // a found paper has no such lines
  });

  group('View (29 Dec: the phone only named a paper\'s file; the website shows it)', () {
    Map<String, dynamic> withOwnBidPage() {
      final form = _form();
      (form['papers'] as List).add({'i': 7, 'name': 'Turnover', 'title': 'Turnover', 'state': 'found', 'file': 'In your bid: Bidder Turnover'});
      return form;
    }

    testWidgets('a paper with a saved file has View; a missing paper and a page of the own bid have none', (t) async {
      phone(t);
      await t.pumpWidget(_screen(FlowApi([{'step': 'form', 'form': withOwnBidPage()}])));
      await t.pumpAndSettle();
      for (final k in ['paper-view-0', 'paper-view-2', 'paper-view-6']) {
        expect(find.byKey(ValueKey(k), skipOffstage: false), findsOneWidget, reason: k); // found, to check, just chosen
      }
      for (final k in ['paper-view-1', 'paper-view-3', 'paper-view-7']) {
        expect(find.byKey(ValueKey(k), skipOffstage: false), findsNothing, reason: k); // missing, made by us, in the bid
      }
    });

    testWidgets('View opens that paper\'s file', (t) async {
      phone(t);
      final asked = <String>[];
      await t.pumpWidget(
        _screen(
          FlowApi([{'step': 'form', 'form': _form()}]),
          view: (name) async {
            asked.add(name);
            return null;
          },
        ),
      );
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('paper-view-2')));
      await t.tap(find.byKey(const ValueKey('paper-view-2')));
      await t.pumpAndSettle();
      expect(asked, ['lic.pdf']);
      expect(find.byKey(const ValueKey('fx-error')), findsNothing);
    });

    testWidgets('a paper that cannot be opened says why', (t) async {
      phone(t);
      await t.pumpWidget(
        _screen(FlowApi([{'step': 'form', 'form': _form()}]), view: (name) async => '$name is not among your saved documents.'),
      );
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('paper-view-0')));
      await t.tap(find.byKey(const ValueKey('paper-view-0')));
      await t.pumpAndSettle();
      expect(t.widget<Text>(find.byKey(const ValueKey('fx-error'))).data, 'pan.pdf is not among your saved documents.');
    });

    test('the file a form names is found among the saved documents', () {
      final docs = [
        CompanyDocument(id: 'a', name: 'PAN Card.pdf', size: 1),
        CompanyDocument(id: 'b', name: 'GST.pdf', size: 1),
      ];
      expect(matchPaper('PAN Card.pdf', docs)?.id, 'a');
      expect(matchPaper('pan card.PDF', docs)?.id, 'a'); // capitals do not matter
      expect(matchPaper('GST', docs)?.id, 'b'); // nor a dropped ending
      expect(matchPaper('Udyam.pdf', docs), isNull);
      expect(matchPaper('', docs), isNull);
    });

    test('a page of the bidder\'s own bid is not a saved file', () {
      expect(canViewPaper('pan.pdf'), isTrue);
      expect(canViewPaper('In your bid: Bidder Turnover'), isFalse);
      expect(canViewPaper(''), isFalse);
    });
  });

  group('work orders', () {
    Map<String, dynamic> withWorks({bool lt = true, bool boq = false}) => {
      ..._form(),
      'works': {
        'paper': 'Experience of similar services',
        'items': [
          {'name': 'lt.pdf', 'title': 'LT Work Order 2026', 'sure': true, 'why': '', 'on': lt},
          {'name': 'boq.pdf', 'title': 'OHPC BOQ', 'sure': false, 'why': 'it reads as "Bill of quantities"', 'on': boq},
        ],
      },
    };

    testWidgets('the sure one is ticked, the other is asked with the reason, and no list without work orders', (t) async {
      phone(t);
      await t.pumpWidget(_screen(FlowApi([{'step': 'form', 'form': withWorks()}])));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('fx-works')), findsOneWidget);
      expect(find.text('LT Work Order 2026'), findsOneWidget);
      expect(t.widget<CheckboxListTile>(find.byKey(const ValueKey('fx-work-0'))).value, isTrue);
      expect(t.widget<CheckboxListTile>(find.byKey(const ValueKey('fx-work-1'))).value, isFalse);
      expect(find.byKey(const ValueKey('fx-works-ask')), findsOneWidget);
      expect(find.byKey(const ValueKey('fx-work-why-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('fx-work-why-0')), findsNothing);
      await t.pumpWidget(_screen(FlowApi([{'step': 'form', 'form': _form()}])));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('fx-works')), findsNothing);
    });

    testWidgets('a tick is sent with the ones already ticked, and an untick takes it out', (t) async {
      phone(t);
      final api = FlowApi([
        {'step': 'form', 'form': withWorks()},
        {'step': 'form', 'form': withWorks(boq: true)},
        {'step': 'form', 'form': withWorks(lt: false, boq: true)},
      ]);
      await t.pumpWidget(_screen(api));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('fx-work-1')));
      await t.tap(find.byKey(const ValueKey('fx-work-1')));
      await t.pumpAndSettle();
      expect(api.worksTicked, ['lt.pdf', 'boq.pdf']);
      expect(t.widget<CheckboxListTile>(find.byKey(const ValueKey('fx-work-1'))).value, isTrue);
      await t.ensureVisible(find.byKey(const ValueKey('fx-work-0')));
      await t.tap(find.byKey(const ValueKey('fx-work-0')));
      await t.pumpAndSettle();
      expect(api.worksTicked, ['boq.pdf']);
    });
  });

  group('other papers from the company profile', () {
    Map<String, dynamic> withExtras(List<String> ticked) => {
      ..._form(),
      'extra_options': [
        {'name': 'auth.pdf', 'title': 'Authorisation of Signatory'},
        {'name': 'trade.pdf', 'title': 'Trade name change'},
      ],
      'extra': ticked,
    };

    testWidgets('are listed with empty boxes and hidden when there are none', (t) async {
      phone(t);
      await t.pumpWidget(_screen(FlowApi([{'step': 'form', 'form': withExtras([])}])));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('fx-extras')), findsOneWidget);
      expect(find.text('Authorisation of Signatory'), findsOneWidget);
      expect(find.text('auth.pdf'), findsOneWidget);
      expect(t.widget<CheckboxListTile>(find.byKey(const ValueKey('fx-extra-0'))).value, isFalse);
      await t.pumpWidget(_screen(FlowApi([{'step': 'form', 'form': _form()}])));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('fx-extras')), findsNothing);
    });

    testWidgets('a tick is sent with the ones already ticked, and an untick takes it out', (t) async {
      phone(t);
      final api = FlowApi([
        {'step': 'form', 'form': withExtras(['trade.pdf'])},
        {'step': 'form', 'form': withExtras(['trade.pdf', 'auth.pdf'])},
        {'step': 'form', 'form': withExtras(['auth.pdf'])},
      ]);
      await t.pumpWidget(_screen(api));
      await t.pumpAndSettle();
      expect(t.widget<CheckboxListTile>(find.byKey(const ValueKey('fx-extra-1'))).value, isTrue);
      await t.ensureVisible(find.byKey(const ValueKey('fx-extra-0')));
      await t.tap(find.byKey(const ValueKey('fx-extra-0')));
      await t.pumpAndSettle();
      expect(api.ticked, ['auth.pdf', 'trade.pdf']);
      expect(t.widget<CheckboxListTile>(find.byKey(const ValueKey('fx-extra-0'))).value, isTrue);
      await t.tap(find.byKey(const ValueKey('fx-extra-1')));
      await t.pumpAndSettle();
      expect(api.ticked, ['auth.pdf']);
    });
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

  testWidgets('the bidder can ask "whose bid is this" again, and keep the answer', (t) async {
    phone(t);
    final saved = {..._form(), 'client': true, 'firm': 'Acme Traders', 'saved': true, 'done': 'Saved: 6 papers and 0 details are ready for this bid.'};
    final api = FlowApi([
      {'step': 'form', 'form': saved, 'can_change_firm': true},
      {'step': 'firm', 'bid_firm': 'Acme Traders', 'own_firm': 'Digal Solutions', 'current': 'client'},
      {'step': 'form', 'form': saved, 'can_change_firm': true},
    ]);
    await t.pumpWidget(_screen(api));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('fx-client-firm')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('fx-change-firm')));
    await t.pumpAndSettle();
    expect(api.calls, contains('ask-firm'));
    expect(find.byKey(const ValueKey('fx-firm-warn')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('fx-firm-keep')));
    await t.pumpAndSettle();
    expect(api.calls, contains('firm:client'));
    expect(find.byKey(const ValueKey('fx-update')), findsOneWidget);
  });

  testWidgets('the first time the question has no Keep button; no link when the bid is in the saved firm\'s name', (t) async {
    phone(t);
    final first = FlowApi([{'step': 'firm', 'bid_firm': 'Acme Traders', 'own_firm': 'Digal Solutions'}]);
    await t.pumpWidget(_screen(first));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('fx-firm-keep')), findsNothing);
    expect(find.byKey(const ValueKey('fx-firm-warn')), findsNothing);
    final own = FlowApi([{'step': 'form', 'form': _form()}]);
    await t.pumpWidget(_screen(own));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('fx-change-firm')), findsNothing);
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

  group('a saved file the app kept out of the bid', () {
    Map<String, dynamic> withAside({String file = 'gst-2024.pdf', bool na = false}) {
      final form = _form();
      (form['papers'] as List)[1] = {
        'i': 1,
        'name': 'GST',
        'title': 'GST certificate',
        'state': na ? 'na' : 'missing',
        'hint': 'Your saved file $file was not attached: It is in the name of another firm.',
        'aside_file': file,
        'na': na,
        'may_na': na,
      };
      return form;
    }

    test('the form reads the file that was set aside; an older server sends none', () {
      expect(FixForm.fromJson(withAside()).papers[1].asideFile, 'gst-2024.pdf');
      expect(FixForm.fromJson(_form()).papers.every((p) => p.asideFile.isEmpty), isTrue);
    });

    testWidgets('it says why, and "Use ... anyway" puts that file in the paper\'s place', (t) async {
      phone(t);
      final api = FlowApi([{'step': 'form', 'form': withAside()}]);
      await t.pumpWidget(_screen(api));
      await t.pumpAndSettle();
      expect(find.textContaining('was not attached', skipOffstage: false), findsOneWidget);
      final use = find.byKey(const ValueKey('paper-use-aside-1'), skipOffstage: false);
      expect(use, findsOneWidget);
      expect(find.text('Use gst-2024.pdf anyway', skipOffstage: false), findsOneWidget);
      await t.ensureVisible(use);
      await t.tap(use);
      await t.pumpAndSettle();
      expect(api.calls, containsAllInOrder(['saved-list', 'saved:1:d1']));
    });

    testWidgets('a file that has left the saved documents: said, and nothing is attached', (t) async {
      phone(t);
      final api = FlowApi([{'step': 'form', 'form': withAside(file: 'old-licence.pdf')}]);
      await t.pumpWidget(_screen(api));
      await t.pumpAndSettle();
      final use = find.byKey(const ValueKey('paper-use-aside-1'), skipOffstage: false);
      await t.ensureVisible(use);
      await t.tap(use);
      await t.pumpAndSettle();
      expect(find.textContaining('is no longer in your saved documents', skipOffstage: false), findsOneWidget);
      expect(api.calls.where((c) => c.startsWith('saved:')), isEmpty);
    });

    testWidgets('no file set aside, or the paper marked not applicable: no such button', (t) async {
      phone(t);
      await t.pumpWidget(_screen(FlowApi([{'step': 'form', 'form': _form()}])));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('paper-use-aside-1'), skipOffstage: false), findsNothing);
      await t.pumpWidget(_screen(FlowApi([{'step': 'form', 'form': withAside(na: true)}])));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('paper-use-aside-1'), skipOffstage: false), findsNothing);
    });
  });

  group('the EMD card', () {
    Future<FlowApi> openEmd(WidgetTester t, List<Map<String, dynamic>> forms) async {
      phone(t);
      final api = FlowApi([for (final f in forms) {'step': 'form', 'form': f}]);
      await t.pumpWidget(_screen(api));
      await t.pumpAndSettle();
      return api;
    }

    testWidgets('a tender without an EMD has no card', (t) async {
      await openEmd(t, [_form()]);
      expect(find.byKey(const ValueKey('emd-card')), findsNothing);
    });

    testWidgets('exemption: the card shows the certificate; the EMD papers and details are not in the lists', (t) async {
      await openEmd(t, [_emdForm('exempt')]);
      expect(find.byKey(const ValueKey('emd-card')), findsOneWidget);
      expect(find.text('This tender asks for an EMD of Rs. 60,000.'), findsOneWidget);
      expect(find.byKey(const ValueKey('paper-7')), findsOneWidget); // the certificate, inside the card only
      expect(find.text('NSIC.pdf'), findsOneWidget);
      expect(find.byKey(const ValueKey('paper-8')), findsNothing); // the payment proof is not asked
      expect(find.byKey(const ValueKey('detail-EMD payment reference')), findsNothing);
      expect(find.byKey(const ValueKey('detail-EMD - how it is covered')), findsNothing); // never a text box
      expect(find.byKey(const ValueKey('emd-wrong')), findsNothing);
      // the choice made is switched off, the other one can be tapped
      expect(t.widget<OutlinedButton>(find.byKey(const ValueKey('emd-exempt'))).onPressed, isNull);
      expect(t.widget<OutlinedButton>(find.byKey(const ValueKey('emd-paid'))).onPressed, isNotNull);
    });

    testWidgets('choosing Paid is sent to the server; the payment box and the proof then show', (t) async {
      // (what is typed in the form is kept first - one answer - then the choice is sent - the next answer)
      final api = await openEmd(t, [_emdForm('exempt'), _emdForm('exempt'), _emdForm('paid')]);
      await t.ensureVisible(find.byKey(const ValueKey('emd-paid')));
      await t.tap(find.byKey(const ValueKey('emd-paid')));
      await t.pumpAndSettle();
      expect(api.calls, containsAllInOrder(['values', 'emd:paid']));
      expect(find.byKey(const ValueKey('detail-EMD payment reference')), findsOneWidget);
      expect(find.byKey(const ValueKey('paper-8')), findsOneWidget);
      expect(find.byKey(const ValueKey('paper-7')), findsNothing); // the certificate is not asked with Paid
      expect(find.byKey(const ValueKey('paper-na-8')), findsNothing); // the choice decides, not a tick
    });

    testWidgets('a tender that rules out exemption offers only Paid', (t) async {
      await openEmd(t, [_emdForm('paid', allowed: false)]);
      expect(find.byKey(const ValueKey('emd-exempt')), findsNothing);
      expect(find.byKey(const ValueKey('emd-paid')), findsOneWidget);
    });

    testWidgets('what is wrong with the EMD is shown once a choice is made', (t) async {
      await openEmd(t, [_emdForm('', wrong: 'Choose how the EMD is covered: exemption claimed, or paid')]);
      expect(find.byKey(const ValueKey('emd-wrong')), findsNothing); // (nothing chosen yet: no red line at the start)
      await openEmd(t, [_emdForm('exempt', wrong: 'No exemption certificate is given yet: upload it above, or choose Paid')]);
      expect(find.byKey(const ValueKey('emd-wrong')), findsOneWidget);
    });

    test('the model reads the EMD fields and stays calm without them', () {
      final form = FixForm.fromJson(_emdForm('paid'));
      expect(form.emd!.choice, 'paid');
      expect(form.emd!.allowed, isTrue);
      expect(form.papers.where((p) => p.emd.isNotEmpty).map((p) => p.emd), ['exempt', 'paid']);
      expect(form.details.where((d) => d.emd).length, 2);
      expect(form.details.firstWhere((d) => d.options.isNotEmpty).options, ['Exemption claimed', 'Paid']);
      final old = FixForm.fromJson(_form()); // a server from before the EMD question
      expect(old.emd, isNull);
      expect(old.papers.every((p) => p.emd.isEmpty), isTrue);
      expect(old.details.every((d) => !d.emd && d.options.isEmpty), isTrue);
    });
  });
}
