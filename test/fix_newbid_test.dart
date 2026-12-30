import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tender_agent_mobile/models/fix_flow.dart';
import 'package:tender_agent_mobile/screens/fix_newbid_screen.dart';
import 'package:tender_agent_mobile/services/api_client.dart';

class NbApi extends ApiClient {
  NbApi(this.steps);
  final List<Map<String, dynamic>> steps;
  final calls = <String>[];
  int _n = 0;

  FixNewBid _next() {
    final j = steps[_n < steps.length ? _n : steps.length - 1];
    _n++;
    return FixNewBid.fromJson(j);
  }

  @override
  Future<FixNewBid> fixNewBid() async {
    calls.add('state');
    return _next();
  }

  @override
  Future<FixNewBid> fixNewBidCompany(Map<String, String> details) async {
    calls.add('company:${(details.entries.toList()..sort((a, b) => a.key.compareTo(b.key))).map((e) => '${e.key}=${e.value}').join(',')}');
    return _next();
  }

  @override
  Future<FixNewBid> fixNewBidSend() async {
    calls.add('send');
    return _next();
  }

  @override
  Future<FixNewBid> fixNewBidStart() async {
    calls.add('start');
    return _next();
  }

  @override
  Future<FixNewBid> fixNewBidLeft(Map<String, String> answers) async {
    calls.add('left:${(answers.entries.toList()..sort((a, b) => a.key.compareTo(b.key))).map((e) => '${e.key}=${e.value}').join(',')}');
    return _next();
  }

  @override
  Future<FixFlow> fixFlowAskFirm() async {
    calls.add('ask-firm');
    return FixFlow.fromJson({'step': 'firm', 'bid_firm': 'Acme Traders', 'own_firm': 'Digal Solutions', 'current': 'client'});
  }

  @override
  Future<FixNewBid> fixNewBidReset() async {
    calls.add('reset');
    return _next();
  }

  @override
  Future<FixDownload> fixNewBidDownload({bool pdf = false}) async {
    calls.add('download');
    return FixDownload('Bid_Documents_T9.docx', Uint8List.fromList([1, 2, 3, 4]));
  }

  final choices = <Map<String, Object>>[]; // the file choices sent
  Map<String, dynamic> made = {
    'name': 'Bid_Files_T9.zip',
    'ok': true,
    'letters_pdf': true,
    'rows': [
      {'file': '1_Experience_Criteria_T9.pdf', 'line': '1_Experience_Criteria_T9.pdf - 2.0 MB, 12 pages', 'ok': true, 'note': ''},
      {'file': '', 'line': 'NO PAPER for the box "Bidder Turnover"', 'ok': true, 'empty': true, 'note': 'NO PAPER'},
    ],
  };

  @override
  Future<FixNewBid> fixNewBidFiles(Map<String, Object> choice) async {
    calls.add('files');
    choices.add(choice);
    return _next();
  }

  @override
  Future<NewBidFilesMade> fixNewBidFilesPrepare() async {
    calls.add('prepare');
    return NewBidFilesMade.fromJson(made);
  }

  @override
  Future<FixDownload> fixNewBidFilesDownload() async {
    calls.add('files-download');
    return FixDownload('Bid_Files_T9.zip', Uint8List.fromList([1, 2, 3, 4, 5, 6]));
  }
}

Map<String, dynamic> _done({String mode = 'one', int mb = 10, int pages = 100, String pan = 'atc'}) => {
  'step': 'done',
  'ref': 'T-9',
  'ask': [],
  'by_hand': [],
  'notes': [],
  'files': {
    'mode': mode,
    'suggested': 'separate',
    'mb': mb,
    'pages': pages,
    'boxes': ['Experience Criteria', 'Certificate (Requested in ATC)'],
    'slots': [
      {'key': 'exp', 'box': 'Experience Criteria'},
      {'key': 'atc', 'box': 'Certificate (Requested in ATC)'},
    ],
    'papers': [
      {'id': 'PAN|pan.pdf', 'title': 'PAN', 'file': 'pan.pdf', 'box': pan},
      {'id': 'WO|wo.pdf', 'title': 'Work order', 'file': 'wo.pdf', 'box': 'exp'},
    ],
    'letters': 'Certificate (Requested in ATC)',
  },
};

Widget _screen(NbApi api, {List<String>? saved, Future<void> Function()? openSettings}) => MaterialApp(
  key: UniqueKey(),
  home: FixNewBidScreen(
    api: api,
    pollEvery: const Duration(milliseconds: 10),
    onOpenSettings: openSettings,
    save: (name, bytes) async {
      saved?.add('$name:${bytes.length}');
      return null;
    },
  ),
);

void main() {
  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(800, 4200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
  }

  testWidgets('ready: Create new bid starts, shows the progress, then the download', (t) async {
    phone(t);
    final saved = <String>[];
    final api = NbApi([
      {'step': 'ready'},
      {'step': 'working', 'steps': ['Reading the tender'], 'elapsed': 65},
      {'step': 'done', 'ref': 'T-9', 'ask': [], 'by_hand': [], 'notes': []},
    ]);
    await t.pumpWidget(_screen(api, saved: saved));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('nb-create')));
    await t.pump();
    await t.pump();
    expect(find.text('Reading the tender'), findsOneWidget);
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 20));
    }
    expect(api.calls.take(2), ['state', 'start']);
    expect(find.byKey(const ValueKey('nb-done')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('nb-download')));
    await t.pumpAndSettle();
    expect(saved, ['Bid_Documents_T9.docx:4']);
  });

  group('one file or separate files', () {
    testWidgets('one file: the Word download as before; choosing separate files is sent', (t) async {
      phone(t);
      final saved = <String>[];
      final api = NbApi([_done(), _done(mode: 'separate')]);
      await t.pumpWidget(_screen(api, saved: saved));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('nb-files-prepare')), findsNothing);
      await t.tap(find.byKey(const ValueKey('nb-download')));
      await t.pumpAndSettle();
      expect(saved, ['Bid_Documents_T9.docx:4']);
      await t.tap(find.byKey(const ValueKey('nb-files-separate')));
      await t.pumpAndSettle();
      expect(api.choices, [
        {'mode': 'separate'},
      ]);
      expect(find.byKey(const ValueKey('nb-download')), findsNothing);
      expect(find.byKey(const ValueKey('nb-files-boxes')), findsOneWidget);
      expect(t.widget<TextField>(find.byKey(const ValueKey('nb-files-mb'))).controller!.text, '10');
      expect(t.widget<TextField>(find.byKey(const ValueKey('nb-files-pages'))).controller!.text, '100');
    });

    testWidgets('prepare lists each file, then the zip is downloaded; a changed limit is sent first', (t) async {
      phone(t);
      final saved = <String>[];
      final api = NbApi([_done(mode: 'separate'), _done(mode: 'separate', pages: 40)]);
      await t.pumpWidget(_screen(api, saved: saved));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('nb-files-download')), findsNothing);
      await t.enterText(find.byKey(const ValueKey('nb-files-pages')), '40');
      await t.tap(find.byKey(const ValueKey('nb-files-prepare')));
      await t.pumpAndSettle();
      expect(api.choices, [
        {'mb': 10, 'pages': 40},
      ]);
      expect(api.calls.skip(1), ['files', 'prepare']);
      expect(find.text('1_Experience_Criteria_T9.pdf - 2.0 MB, 12 pages'), findsOneWidget);
      expect(t.widget<Text>(find.byKey(const ValueKey('nb-files-row-1'))).style!.color, const Color(0xFFDC2626));
      expect(find.byKey(const ValueKey('nb-files-over')), findsNothing);
      await t.tap(find.byKey(const ValueKey('nb-files-download')));
      await t.pumpAndSettle();
      expect(saved, ['Bid_Files_T9.zip:6']);
    });

    testWidgets('a limit that is not a number is not sent', (t) async {
      phone(t);
      final api = NbApi([_done(mode: 'separate')]);
      await t.pumpWidget(_screen(api));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('nb-files-mb')), 'ten');
      await t.tap(find.byKey(const ValueKey('nb-files-prepare')));
      await t.pumpAndSettle();
      expect(api.calls, ['state']);
      expect(find.byKey(const ValueKey('nb-error')), findsOneWidget);
    });

    testWidgets('a paper moved to another box is sent with the others', (t) async {
      phone(t);
      final api = NbApi([_done(mode: 'separate'), _done(mode: 'separate', pan: 'exp')]);
      await t.pumpWidget(_screen(api));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('nb-files-papers')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('nb-files-box-0')));
      await t.pumpAndSettle();
      await t.tap(find.text('Experience Criteria').last);
      await t.pumpAndSettle();
      expect(api.choices, [
        {
          'placing': {'PAN|pan.pdf': 'exp', 'WO|wo.pdf': 'exp'},
        },
      ]);
    });

    testWidgets('an older server without the choice shows only the Word download', (t) async {
      phone(t);
      final api = NbApi([
        {'step': 'done', 'ref': 'T-9', 'ask': [], 'by_hand': [], 'notes': []},
      ]);
      await t.pumpWidget(_screen(api));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('nb-download')), findsOneWidget);
      expect(find.byKey(const ValueKey('nb-files-one')), findsNothing);
    });
  });

  testWidgets('gate: Open Settings opens Settings and the page checks again when it closes', (t) async {
    phone(t);
    final api = NbApi([
      {'step': 'gate', 'company': <String, dynamic>{}, 'values': <String, dynamic>{}, 'assets': ['Letterhead', 'Seal']},
      {'step': 'ready'},
    ]);
    var opened = 0;
    await t.pumpWidget(_screen(api, openSettings: () async => opened++));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('nb-settings')));
    await t.pumpAndSettle();
    expect(opened, 1);
    expect(api.calls, ['state', 'state']);
    expect(find.byKey(const ValueKey('nb-create')), findsOneWidget);
  });

  testWidgets('gate: without a way to open Settings there is no Open Settings button', (t) async {
    phone(t);
    final api = NbApi([
      {'step': 'gate', 'company': <String, dynamic>{}, 'values': <String, dynamic>{}, 'assets': ['Seal']},
    ]);
    await t.pumpWidget(_screen(api));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('nb-settings')), findsNothing);
    expect(find.byKey(const ValueKey('nb-recheck')), findsOneWidget);
  });

  testWidgets('gate: the missing company details are asked and sent; assets are listed', (t) async {
    phone(t);
    final api = NbApi([
      {
        'step': 'gate',
        'company': {'city': 'City', 'phone': 'Phone number'},
        'values': {'company_name': 'Digal Solutions', 'city': '', 'phone': ''},
        'assets': ['Seal'],
      },
      {'step': 'ready'},
    ]);
    await t.pumpWidget(_screen(api));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('nb-asset-Seal')), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('nb-field-city')), 'Jharsuguda');
    await t.enterText(find.byKey(const ValueKey('nb-field-phone')), '8458066713');
    await t.ensureVisible(find.byKey(const ValueKey('nb-company-save')));
    await t.tap(find.byKey(const ValueKey('nb-company-save')));
    await t.pumpAndSettle();
    expect(api.calls.last, 'company:city=Jharsuguda,company_name=Digal Solutions,phone=8458066713');
    expect(find.byKey(const ValueKey('nb-create')), findsOneWidget);
  });

  testWidgets('send: details and papers are saved but not sent - the button sends them and the page waits', (t) async {
    phone(t);
    final api = NbApi([
      {'step': 'send'},
      {'step': 'waiting'},
    ]);
    await t.pumpWidget(_screen(api));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('nb-send-note')), findsOneWidget);
    expect(find.byKey(const ValueKey('nb-create')), findsNothing);
    await t.tap(find.byKey(const ValueKey('nb-send')));
    await t.pumpAndSettle();
    expect(api.calls, ['state', 'send']);
    expect(find.byKey(const ValueKey('nb-waiting')), findsOneWidget);
    expect(find.byKey(const ValueKey('nb-send')), findsNothing);
  });

  testWidgets('waiting: Check again reads the state and shows the button once approved', (t) async {
    phone(t);
    final api = NbApi([
      {'step': 'waiting'},
      {'step': 'ready'},
    ]);
    await t.pumpWidget(_screen(api));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('nb-recheck')));
    await t.pumpAndSettle();
    expect(api.calls, ['state', 'state']);
    expect(find.byKey(const ValueKey('nb-create')), findsOneWidget);
  });

  testWidgets('rejected: the reason is shown, Settings opens, and Send again sends the details', (t) async {
    phone(t);
    final api = NbApi([
      {'step': 'rejected', 'reason': 'PAN does not match'},
      {'step': 'rejected', 'reason': 'PAN does not match'},
      {'step': 'waiting'},
    ]);
    var opened = 0;
    await t.pumpWidget(_screen(api, openSettings: () async => opened++));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('nb-rejected')), findsOneWidget);
    expect(find.textContaining('PAN does not match'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('nb-settings')));
    await t.pumpAndSettle();
    expect(opened, 1);
    expect(api.calls, ['state', 'state']);
    await t.tap(find.byKey(const ValueKey('nb-send')));
    await t.pumpAndSettle();
    expect(api.calls.last, 'send');
    expect(find.byKey(const ValueKey('nb-waiting')), findsOneWidget);
  });

  testWidgets('rejected without a reason shows no reason line', (t) async {
    phone(t);
    await t.pumpWidget(_screen(NbApi([{'step': 'rejected', 'reason': ''}])));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('nb-reason')), findsNothing);
    expect(find.byKey(const ValueKey('nb-send')), findsOneWidget);
  });

  testWidgets('papers first: the page closes so the form opens again', (t) async {
    phone(t);
    final api = NbApi([
      {'step': 'ready'},
      {'step': 'papers'},
    ]);
    bool? result;
    await t.pumpWidget(MaterialApp(
      key: UniqueKey(),
      home: Builder(
        builder: (c) => Scaffold(
          body: TextButton(
            key: const ValueKey('open'),
            onPressed: () async => result = await Navigator.of(c).push<bool>(MaterialPageRoute<bool>(builder: (_) => FixNewBidScreen(api: api))),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await t.tap(find.byKey(const ValueKey('open')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('nb-create')));
    await t.pumpAndSettle();
    expect(result, true);
  });

  testWidgets('a client firm bid says a new bid cannot be created', (t) async {
    phone(t);
    await t.pumpWidget(_screen(NbApi([{'step': 'client'}])));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('nb-client')), findsOneWidget);
    expect(find.byKey(const ValueKey('nb-create')), findsNothing);
  });

  testWidgets('a client firm bid can ask "whose bid is this" again: the page closes so the form opens again', (t) async {
    phone(t);
    final api = NbApi([{'step': 'client'}]);
    bool? result;
    await t.pumpWidget(MaterialApp(
      key: UniqueKey(),
      home: Builder(
        builder: (c) => Scaffold(
          body: TextButton(
            key: const ValueKey('open'),
            onPressed: () async => result = await Navigator.of(c).push<bool>(MaterialPageRoute<bool>(builder: (_) => FixNewBidScreen(api: api))),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await t.tap(find.byKey(const ValueKey('open')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('nb-change-firm')));
    await t.pumpAndSettle();
    expect(api.calls, contains('ask-firm'));
    expect(result, true);
  });

  testWidgets('the blanks left: typed answers and a yes / no are sent by their number', (t) async {
    phone(t);
    final api = NbApi([
      {
        'step': 'done',
        'ask': [
          {'label': "Father's name", 'forms': ['Undertaking'], 'applies': false, 'condition': ''},
          {'label': 'Confirm that this form applies', 'forms': ['Partnership form'], 'applies': true, 'condition': 'only if a partnership'},
        ],
      },
      {'step': 'done', 'ask': []},
    ]);
    await t.pumpWidget(_screen(api));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('nb-left')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('left-0')), 'Ram Das');
    await t.tap(find.byKey(const ValueKey('left-1-no')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('left-save')));
    await t.pumpAndSettle();
    expect(api.calls.last, 'left:0=Ram Das,1=no');
    expect(find.byKey(const ValueKey('nb-left')), findsNothing);
  });

  testWidgets('a failed drafting is shown with Try again', (t) async {
    phone(t);
    final api = NbApi([
      {'step': 'error', 'error': 'AI is busy'},
      {'step': 'ready'},
    ]);
    await t.pumpWidget(_screen(api));
    await t.pumpAndSettle();
    expect(find.text('AI is busy'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('nb-again')));
    await t.pumpAndSettle();
    expect(api.calls, ['state', 'reset']);
    expect(find.byKey(const ValueKey('nb-create')), findsOneWidget);
  });
}
