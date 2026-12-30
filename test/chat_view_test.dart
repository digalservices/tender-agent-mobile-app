import 'package:flutter_test/flutter_test.dart';
import 'package:tender_agent_mobile/services/chat_view.dart';

/// 27 Dec, step 3: the phone shows the chat tender by tender - the same rules as the website (chat_threads.py).
void main() {
  // search question, search answer, 222 x2, 111 x2, general x2, 111 x3
  const labels = ['search', 'search', '222', '222', '111', '111', 'general', 'general', '111', '111', '111'];
  const users = [true, false, true, false, true, false, true, false, true, false, false];

  test('the search on top and the thread of the newest message', () {
    final v = chatView(labels, users);
    expect(v.pinned, [0, 1]);
    expect(v.thread, '111');
    expect(v.idxs, [4, 5, 8, 9, 10]);
  });

  test('right after a search only the search', () {
    final v = chatView(labels.sublist(0, 2), users.sublist(0, 2));
    expect(v.pinned, [0, 1]);
    expect(v.thread, '');
    expect(v.idxs, isEmpty);
    expect(v.isEmpty, isFalse);
  });

  test('a thread opened in History', () {
    expect(chatView(labels, users, opened: '222').idxs, [2, 3]);
    expect(chatView(labels, users, opened: 'general').idxs, [6, 7]);
    expect(chatView(labels, users, opened: '404').thread, '111'); // not there: the newest
  });

  test('the newest search is on top and the older ones are earlier searches', () {
    final l = [...labels, 'search', 'search'];
    final u = [...users, true, false];
    expect(chatView(l, u).pinned, [11, 12]);
    expect(chatView(l, u).thread, '');
    final earlier = chatView(l, u, opened: searchThread);
    expect(earlier.pinned, [11, 12]);
    expect(earlier.idxs, [0, 1]);
  });

  test('New chat shows nothing of before', () {
    final empty = chatView(labels, users, fresh: labels.length);
    expect(empty.isEmpty, isTrue);
    final l = [...labels, '222', '222'];
    final u = [...users, true, false];
    expect(chatView(l, u, fresh: 11).idxs, [11, 12]); // only the new work
    expect(chatView(l, u, fresh: 11, opened: '222').idxs, [2, 3, 11, 12]); // History: all of it
  });

  test('an empty chat', () {
    expect(chatView(const [], const []).isEmpty, isTrue);
    expect(chatPage(const [], null).idxs, isEmpty);
    expect(chatPage(const [], null).total, 1);
  });

  test('a long thread opens on its newest page, which is full', () {
    final idxs = [for (var i = 100; i < 114; i++) i]; // 14 messages
    final newest = chatPage(idxs, null);
    expect(newest.idxs, [108, 109, 110, 111, 112, 113]);
    expect(newest.number, 3);
    expect(newest.total, 3);
    expect(chatPage(idxs, 2).idxs, [102, 103, 104, 105, 106, 107]);
    expect(chatPage(idxs, 1).idxs, [100, 101]);
    expect(chatPage(idxs, 9).number, 3); // a page that is not there: the newest
    expect(chatPage(idxs, 0).number, 3);
  });

  test('every message is on exactly one page', () {
    for (var n = 0; n < 40; n++) {
      final idxs = [for (var i = 0; i < n; i++) i];
      final total = chatPage(idxs, null).total;
      final seen = [for (var p = 1; p <= total; p++) ...chatPage(idxs, p).idxs];
      expect(seen, idxs);
    }
  });

  test('a short thread is one page', () {
    expect(chatPage([3, 9], null).total, 1);
    expect(chatPage([0, 1, 2, 3, 4, 5], null).total, 1);
    expect(chatPage([0, 1, 2, 3, 4, 5, 6], null).total, 2);
  });
}
