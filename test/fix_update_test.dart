import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tender_agent_mobile/models/fix_flow.dart';
import 'package:tender_agent_mobile/screens/fix_form_screen.dart';
import 'package:tender_agent_mobile/screens/fix_update_screen.dart';
import 'package:tender_agent_mobile/services/api_client.dart';

Map<String, dynamic> _form({bool saved = false}) => {
  'tender': {'ref': 'T-9', 'title': 'Water supply O&M'},
  'client': false,
  'firm': 'Digal Solutions',
  'papers': [
    {'i': 0, 'name': 'PAN card', 'title': 'PAN card', 'state': 'found', 'file': 'pan.pdf'},
  ],
  'details': [
    {'i': 0, 'name': 'Bank - Account number', 'label': 'Account number', 'group': 'Bank', 'type': 'text', 'value': ''},
  ],
  'open_papers': 0,
  'open_details': 1,
  'to_check': 0,
  'alert': '',
  'saved': saved,
  'done': saved ? 'Saved. Your papers and details are ready.' : '',
};

class SaveApi extends ApiClient {
  SaveApi({this.inOrder = true, this.strict = false});
  final bool inOrder, strict;
  final calls = <String>[];

  @override
  Future<FixFlow> fixFlow() async {
    calls.add('flow');
    return FixFlow.fromJson({'step': 'form', 'form': _form(saved: (calls.contains('save') || calls.contains('save-anyway')) && !calls.contains('reopen'))});
  }

  @override
  Future<FixFlow> fixFlowValues(Map<String, Object> values) async {
    calls.add('values');
    return fixFlow();
  }

  @override
  Future<FixCheck> fixCheck() async {
    calls.add('check');
    return FixCheck.fromJson({
      'papers': inOrder ? {} : {'GST': 'not given'},
      'details': inOrder ? {} : {'Bank - Account number': 'is empty'},
      'cautions': [],
      'in_order': inOrder,
      'strict': strict,
    });
  }

  @override
  Future<FixFlow> fixSave({bool anyway = false}) async {
    calls.add(anyway ? 'save-anyway' : 'save');
    return fixFlow();
  }

  @override
  Future<FixFlow> fixReopen() async {
    calls.add('reopen');
    return fixFlow();
  }
}

Widget _formScreen(SaveApi api) => MaterialApp(
  key: UniqueKey(),
  home: FixFormScreen(api: api, pollEvery: const Duration(milliseconds: 10), pick: () async => null),
);

class UpdApi extends ApiClient {
  UpdApi(this.steps);
  final List<Map<String, dynamic>> steps;
  final calls = <String>[];
  int _n = 0;

  FixUpdate _next() {
    final j = steps[_n < steps.length ? _n : steps.length - 1];
    _n++;
    return FixUpdate.fromJson(j);
  }

  @override
  Future<FixUpdate> fixUpdate() async {
    calls.add('update');
    return _next();
  }

  @override
  Future<FixUpdate> fixUpdateFile(String name, Uint8List data) async {
    calls.add('file:$name:${data.length}');
    return _next();
  }

  @override
  Future<FixUpdate> fixUpdateWord(String file) async {
    calls.add('word:$file');
    return _next();
  }

  @override
  Future<FixUpdate> fixUpdatePdf(String file, List<String> chosen) async {
    calls.add('pdf:$file:${chosen.join('|')}');
    return _next();
  }

  @override
  Future<FixUpdate> fixUpdateLeft(Map<String, String> answers) async {
    calls.add('left:${answers.entries.map((e) => '${e.key}=${e.value}').join(',')}');
    return _next();
  }

  @override
  Future<FixUpdate> fixUpdateReset() async {
    calls.add('reset');
    return _next();
  }

  @override
  Future<FixDownload> fixUpdateDownload() async {
    calls.add('download');
    return FixDownload('Updated_bid.docx', Uint8List.fromList([1, 2, 3]));
  }
}

Widget _updScreen(UpdApi api, {PaperPicker? pick, List<String>? saved}) => MaterialApp(
  key: UniqueKey(),
  home: FixUpdateScreen(
    api: api,
    pollEvery: const Duration(milliseconds: 10),
    pick: pick ?? (() async => null),
    save: (name, bytes) async {
      saved?.add('$name:${bytes.length}');
      return null;
    },
  ),
);

Map<String, dynamic> _done({bool pdf = false}) => {
  'step': 'done',
  'kind': pdf ? 'pdf' : 'word',
  'name': pdf ? 'bid.pdf' : 'bid.docx',
  'filled': [
    ['Account number', '123'],
  ],
  'left': ['Phone'],
  'added': ['PAN card'],
  'there': [],
  'failed': [],
  'left_out': [],
  'notes': [],
};

void main() {
  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(800, 4200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
  }

  group('save papers and details', () {
    testWidgets('everything in order: saved at once, then Update my bid is offered', (t) async {
      phone(t);
      final api = SaveApi();
      await t.pumpWidget(_formScreen(api));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('fx-finish')));
      await t.tap(find.byKey(const ValueKey('fx-finish')));
      await t.pumpAndSettle();
      expect(api.calls, containsAllInOrder(['check', 'save']));
      expect(find.byKey(const ValueKey('fx-update')), findsOneWidget);
      expect(find.byKey(const ValueKey('fx-done')), findsOneWidget);
    });

    testWidgets('something wrong: it is listed and "Save anyway" saves', (t) async {
      phone(t);
      final api = SaveApi(inOrder: false);
      await t.pumpWidget(_formScreen(api));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('fx-finish')));
      await t.tap(find.byKey(const ValueKey('fx-finish')));
      await t.pumpAndSettle();
      expect(find.text('GST: not given'), findsOneWidget);
      expect(api.calls, isNot(contains('save')));
      await t.tap(find.byKey(const ValueKey('check-anyway')));
      await t.pumpAndSettle();
      expect(api.calls, contains('save-anyway'));
      expect(find.byKey(const ValueKey('fx-update')), findsOneWidget);
    });

    testWidgets('a strict server gives no "Save anyway"', (t) async {
      phone(t);
      final api = SaveApi(inOrder: false, strict: true);
      await t.pumpWidget(_formScreen(api));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('fx-finish')));
      await t.tap(find.byKey(const ValueKey('fx-finish')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('check-anyway')), findsNothing);
      await t.tap(find.byKey(const ValueKey('check-back')));
      await t.pumpAndSettle();
      expect(api.calls, isNot(contains('save')));
    });

    testWidgets('Change papers or details opens the form again', (t) async {
      phone(t);
      final api = SaveApi();
      await t.pumpWidget(_formScreen(api));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('fx-finish')));
      await t.tap(find.byKey(const ValueKey('fx-finish')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('fx-reopen')));
      await t.pumpAndSettle();
      expect(api.calls, contains('reopen'));
      expect(find.byKey(const ValueKey('fx-finish')), findsOneWidget);
    });
  });

  group('update my bid', () {
    testWidgets('a Word bid: Update my bid, wait, then the summary and the download', (t) async {
      phone(t);
      final saved = <String>[];
      final api = UpdApi([
        {'step': 'word', 'files': ['bid.docx']},
        {'step': 'working', 'message': 'Filling the blanks'},
        _done(),
      ]);
      await t.pumpWidget(_updScreen(api, saved: saved));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('up-go-word')));
      for (var i = 0; i < 12; i++) {
        await t.pump(const Duration(milliseconds: 20));
      }
      expect(api.calls.take(2), ['update', 'word:bid.docx']);
      expect(find.byKey(const ValueKey('up-download')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('up-download')));
      await t.pumpAndSettle();
      expect(saved, ['Updated_bid.docx:3']);
    });

    testWidgets('the remaining blanks can be typed', (t) async {
      phone(t);
      final api = UpdApi([_done(), _done()]);
      await t.pumpWidget(_updScreen(api));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('up-left')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('left-0')), '9437000000');
      await t.tap(find.byKey(const ValueKey('left-save')));
      await t.pumpAndSettle();
      expect(api.calls, contains('left:0=9437000000'));
    });

    testWidgets('a PDF bid: only the ticked papers are sent', (t) async {
      phone(t);
      final api = UpdApi([
        {
          'step': 'pdf',
          'files': ['bid.pdf'],
          'name': 'bid.pdf',
          'describe': '12 pages',
          'advice': {'title': 'Add at the end', 'why': 'Pages are fixed', 'notes': []},
          'papers': [
            {'file': 'a.pdf', 'name': 'PAN card', 'ticked': true, 'hit': ''},
            {'file': 'b.pdf', 'name': 'GST', 'ticked': true, 'hit': ''},
          ],
        },
        _done(pdf: true),
      ]);
      await t.pumpWidget(_updScreen(api));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('up-paper-b.pdf')));
      await t.pump();
      await t.tap(find.byKey(const ValueKey('up-go-pdf')));
      await t.pumpAndSettle();
      expect(api.calls, contains('pdf:bid.pdf:a.pdf'));
      expect(find.byKey(const ValueKey('up-left')), findsNothing);
    });

    testWidgets('the bid file is asked for again when it is no longer held', (t) async {
      phone(t);
      final api = UpdApi([
        {'step': 'need_file'},
        {'step': 'word', 'files': ['bid.docx']},
      ]);
      await t.pumpWidget(_updScreen(api, pick: () async => PickedPaper('bid.docx', Uint8List(5))));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('up-give-file')));
      await t.pumpAndSettle();
      expect(api.calls, ['update', 'file:bid.docx:5']);
      expect(find.byKey(const ValueKey('up-go-word')), findsOneWidget);
    });

    testWidgets('a failure is shown with Try again', (t) async {
      phone(t);
      final api = UpdApi([
        {'step': 'error', 'error': 'The bid could not be updated.'},
        {'step': 'word', 'files': ['bid.docx']},
      ]);
      await t.pumpWidget(_updScreen(api));
      await t.pumpAndSettle();
      expect(find.text('The bid could not be updated.'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('up-again')));
      await t.pumpAndSettle();
      expect(api.calls, ['update', 'reset']);
    });
  });
}
