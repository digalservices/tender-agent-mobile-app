import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tender_agent_mobile/widgets/ai_busy.dart';

void main() {
  group('the mark on the AI Analysis tab', () {
    test('working: marked on every page, the AI page too', () {
      expect(aiMark(running: true, unread: false, onAiTab: false), AiMark.working);
      expect(aiMark(running: true, unread: false, onAiTab: true), AiMark.working);
      expect(aiMark(running: true, unread: true, onAiTab: false), AiMark.working);
    });

    test('answer ready: marked only away from the AI page', () {
      expect(aiMark(running: false, unread: true, onAiTab: false), AiMark.ready);
      expect(aiMark(running: false, unread: true, onAiTab: true), AiMark.none);
    });

    test('nothing going on: no mark', () {
      expect(aiMark(running: false, unread: false, onAiTab: false), AiMark.none);
      expect(aiMark(running: false, unread: false, onAiTab: true), AiMark.none);
    });
  });

  group('an answer waiting to be read', () {
    test('the AI finished while the user was on another page', () {
      expect(
        answerWaits(wasRunning: true, running: false, onAiTab: false, unread: false),
        isTrue,
      );
    });

    test('it finished in front of the user: nothing waits', () {
      expect(
        answerWaits(wasRunning: true, running: false, onAiTab: true, unread: false),
        isFalse,
      );
    });

    test('it stays waiting until the AI page is opened', () {
      expect(
        answerWaits(wasRunning: false, running: false, onAiTab: false, unread: true),
        isTrue,
      );
      expect(
        answerWaits(wasRunning: false, running: false, onAiTab: true, unread: true),
        isFalse,
      );
    });

    test('still working, or never started: nothing waits', () {
      expect(
        answerWaits(wasRunning: true, running: true, onAiTab: false, unread: false),
        isFalse,
      );
      expect(
        answerWaits(wasRunning: false, running: false, onAiTab: false, unread: false),
        isFalse,
      );
    });
  });

  group('on the screen', () {
    Future<void> icon(WidgetTester tester, AiMark mark) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AiTabIcon(icon: Icons.psychology, mark: mark)),
      ),
    );

    testWidgets('no mark: the plain icon', (tester) async {
      await icon(tester, AiMark.none);
      expect(find.byIcon(Icons.psychology), findsOneWidget);
      expect(find.byKey(const Key('ai-working')), findsNothing);
      expect(find.byKey(const Key('ai-ready')), findsNothing);
    });

    testWidgets('working: a turning ring on the icon', (tester) async {
      await icon(tester, AiMark.working);
      expect(find.byKey(const Key('ai-working')), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('answer ready: a dot, no ring', (tester) async {
      await icon(tester, AiMark.ready);
      expect(find.byKey(const Key('ai-ready')), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('a second AI job: the line shows, and "View" is handed on', (tester) async {
      var viewed = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showAiBusy(context, () => viewed++),
                child: const Text('ask'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('ask'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.text(aiBusyLine), findsOneWidget);
      await tester.tap(find.text('View'));
      await tester.pump();
      expect(viewed, 1);
    });
  });
}
