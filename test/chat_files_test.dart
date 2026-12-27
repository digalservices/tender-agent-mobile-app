import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tender_agent_mobile/models/fix_flow.dart';
import 'package:tender_agent_mobile/screens/chat_files_screen.dart';
import 'package:tender_agent_mobile/services/api_client.dart';

Map<String, dynamic> _files({int mb = 10, int pages = 100, String pan = 'atc', List<String>? boxes}) => {
  'index': 6,
  'mode': 'separate',
  'suggested': 'separate',
  'mb': mb,
  'pages': pages,
  'boxes': boxes ?? ['Experience Criteria', 'Certificate (Requested in ATC)'],
  'slots': [
    {'key': 'exp', 'box': 'Experience Criteria'},
    {'key': 'atc', 'box': 'Certificate (Requested in ATC)'},
  ],
  'papers': [
    {'id': 'PAN|pan.pdf', 'title': 'PAN', 'file': 'pan.pdf', 'box': pan},
    {'id': 'WO|wo.pdf', 'title': 'Work order', 'file': 'wo.pdf', 'box': 'exp'},
  ],
  'letters': 'Certificate (Requested in ATC)',
};

class FilesApi extends ApiClient {
  FilesApi(this.views);
  final List<Map<String, dynamic>> views; // what the server answers for the choice, in turn; the last one repeats
  final calls = <String>[];
  final choices = <Map<String, Object>>[];
  int _n = 0;
  bool over = false;

  NewBidFiles _next() {
    final j = views[_n < views.length ? _n : views.length - 1];
    _n++;
    return NewBidFiles.fromJson(j);
  }

  @override
  Future<NewBidFiles> chatFiles(int index) async {
    calls.add('files:$index');
    return _next();
  }

  @override
  Future<NewBidFiles> chatFilesSet(int index, Map<String, Object> choice) async {
    calls.add('set:$index');
    choices.add(choice);
    return _next();
  }

  @override
  Future<NewBidFilesMade> chatFilesPrepare(int index) async {
    calls.add('prepare:$index');
    return NewBidFilesMade.fromJson({
      'name': 'Bid_Files_111.zip',
      'ok': !over,
      'letters_pdf': true,
      'rows': [
        {'file': '1_Experience_Criteria_111.pdf', 'line': '1_Experience_Criteria_111.pdf - 2.0 MB, 12 pages', 'ok': !over, 'note': ''},
        {'file': '', 'line': 'NO PAPER for the box "Bidder Turnover"', 'ok': true, 'empty': true, 'note': 'NO PAPER'},
      ],
    });
  }

  @override
  Future<FixDownload> chatFilesDownload(int index) async {
    calls.add('download:$index');
    return FixDownload('Bid_Files_111.zip', Uint8List.fromList([1, 2, 3, 4, 5]));
  }
}

void main() {
  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(800, 4200);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
  }

  Widget screen(FilesApi api, {List<String>? saved}) => MaterialApp(
    home: ChatFilesScreen(
      api: api,
      index: 6,
      save: (name, bytes) async {
        saved?.add('$name:${bytes.length}');
        return null;
      },
    ),
  );

  testWidgets('the page names the tender\'s boxes and starts with the two limits', (t) async {
    phone(t);
    final api = FilesApi([_files()]);
    await t.pumpWidget(screen(api));
    await t.pumpAndSettle();
    expect(api.calls, ['files:6']);
    expect(find.byKey(const ValueKey('cf-boxes')), findsOneWidget);
    expect(t.widget<TextField>(find.byKey(const ValueKey('cf-mb'))).controller!.text, '10');
    expect(t.widget<TextField>(find.byKey(const ValueKey('cf-pages'))).controller!.text, '100');
    expect(find.byKey(const ValueKey('cf-download')), findsNothing);
  });

  testWidgets('a tender that names no boxes says the usual ones are used', (t) async {
    phone(t);
    await t.pumpWidget(screen(FilesApi([_files(boxes: [])])));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('cf-usual')), findsOneWidget);
    expect(find.byKey(const ValueKey('cf-boxes')), findsNothing);
  });

  testWidgets('prepare lists each file, then the zip is downloaded; a changed limit is sent first', (t) async {
    phone(t);
    final saved = <String>[];
    final api = FilesApi([_files(), _files(pages: 40)]);
    await t.pumpWidget(screen(api, saved: saved));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('cf-pages')), '40');
    await t.tap(find.byKey(const ValueKey('cf-prepare')));
    await t.pumpAndSettle();
    expect(api.choices, [
      {'mb': 10, 'pages': 40},
    ]);
    expect(api.calls.skip(1), ['set:6', 'prepare:6']);
    expect(find.text('1_Experience_Criteria_111.pdf - 2.0 MB, 12 pages'), findsOneWidget);
    expect(t.widget<Text>(find.byKey(const ValueKey('cf-row-1'))).style!.color, const Color(0xFFDC2626));
    expect(find.byKey(const ValueKey('cf-over')), findsNothing);
    await t.tap(find.byKey(const ValueKey('cf-download')));
    await t.pumpAndSettle();
    expect(saved, ['Bid_Files_111.zip:5']);
  });

  testWidgets('a file over the limit is said in red', (t) async {
    phone(t);
    final api = FilesApi([_files()])..over = true;
    await t.pumpWidget(screen(api));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('cf-prepare')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('cf-over')), findsOneWidget);
    expect(t.widget<Text>(find.byKey(const ValueKey('cf-row-0'))).style!.color, const Color(0xFFDC2626));
  });

  testWidgets('a limit that is not a number is not sent', (t) async {
    phone(t);
    final api = FilesApi([_files()]);
    await t.pumpWidget(screen(api));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('cf-mb')), 'ten');
    await t.tap(find.byKey(const ValueKey('cf-prepare')));
    await t.pumpAndSettle();
    expect(api.calls, ['files:6']);
    expect(find.byKey(const ValueKey('cf-error')), findsOneWidget);
  });

  testWidgets('a paper moved to another box is sent with the others', (t) async {
    phone(t);
    final api = FilesApi([_files(), _files(pan: 'exp')]);
    await t.pumpWidget(screen(api));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('cf-papers')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('cf-box-0')));
    await t.pumpAndSettle();
    await t.tap(find.text('Experience Criteria').last);
    await t.pumpAndSettle();
    expect(api.choices, [
      {
        'placing': {'PAN|pan.pdf': 'exp', 'WO|wo.pdf': 'exp'},
      },
    ]);
  });
}
