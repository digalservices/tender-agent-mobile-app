/// The AI Analysis chat, tender by tender (the same rules as the website's `chat_threads.py`).
///
/// The chat stays ONE list of messages: a download, a form and the ticks of a tender table find a message by its
/// place in that list. The server says the thread of every message - a tender's BID NO, [searchThread] or
/// [generalThread]. What is SHOWN is worked out here: the newest search on top, and under it one thread, a page of it.
library;

const searchThread = 'search';
const generalThread = 'general';

/// How many messages of a thread are on one page.
const chatPageSize = 6;

/// What the page shows: [pinned] is the newest search (its question and its answer), [thread] the thread under it
/// ('' for none) and [idxs] that thread's messages - each a place in the chat's list, oldest first.
class ChatView {
  const ChatView(this.pinned, this.thread, this.idxs);
  final List<int> pinned;
  final String thread;
  final List<int> idxs;
  bool get isEmpty => pinned.isEmpty && idxs.isEmpty;
}

/// [labels]: the thread of every message; [isUser]: whether each is the user's. [opened]: a thread picked in History
/// (shown whole). Without it the page follows the work: the thread of the newest message - none when that is the
/// search itself. [fresh]: "New chat" was pressed, or a new search started, when the chat had this many messages:
/// what is older is not shown (it is in History).
ChatView chatView(List<String> labels, List<bool> isUser, {String opened = '', int fresh = 0}) {
  final n = labels.length;
  if (fresh < 0) fresh = 0;
  if (fresh > n) fresh = n;
  var answer = -1;
  for (var i = n - 1; i >= fresh; i--) {
    if (labels[i] == searchThread && !isUser[i]) {
      answer = i;
      break;
    }
  }
  final pinned = <int>[];
  if (answer >= 0) {
    final asked = answer - 1;
    if (asked >= fresh && labels[asked] == searchThread && isUser[asked]) pinned.add(asked);
    pinned.add(answer);
  }
  var thread = '';
  var start = fresh;
  if (opened.isNotEmpty && labels.contains(opened)) {
    thread = opened;
    start = 0;
  } else if (n > fresh && labels[n - 1] != searchThread) {
    thread = labels[n - 1];
  }
  final idxs = <int>[];
  if (thread.isNotEmpty) {
    for (var i = start; i < n; i++) {
      if (labels[i] == thread && !pinned.contains(i)) idxs.add(i);
    }
  }
  return ChatView(pinned, idxs.isEmpty ? '' : thread, idxs);
}

/// One page of a thread: its messages, its number and how many pages there are. Page 1 is the oldest, the last page
/// the newest. The pages are counted from the NEWEST message back, so the newest page is always full and only page 1
/// can be shorter. [number] null, or one that is not there: the newest page.
class ChatPage {
  const ChatPage(this.idxs, this.number, this.total);
  final List<int> idxs;
  final int number;
  final int total;
}

ChatPage chatPage(List<int> idxs, int? number, {int size = chatPageSize}) {
  if (size < 1) size = 1;
  final total = idxs.isEmpty ? 1 : (idxs.length + size - 1) ~/ size;
  final at = (number == null || number < 1 || number > total) ? total : number;
  final end = idxs.length - (total - at) * size;
  final begin = end - size < 0 ? 0 : end - size;
  return ChatPage(idxs.sublist(begin, end), at, total);
}
