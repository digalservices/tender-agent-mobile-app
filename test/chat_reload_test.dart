import 'package:flutter_test/flutter_test.dart';
import 'package:tender_agent_mobile/models/chat.dart';
import 'package:tender_agent_mobile/services/api_client.dart';
import 'package:tender_agent_mobile/services/chat_controller.dart';

/// 27 Dec: after the form of a chat message is closed without sending, that message is read again, so its list of
/// what is still needed is as the form stands now.
Map<String, dynamic> _msg(String text, {bool form = false}) => {
  'role': 'assistant',
  'text': text,
  'tenders': <Object>[],
  if (form) 'form': {'job': 'docs', 'ref': '111', 'title': 'Road', 'sent': false, 'done': ''},
};

class _Api extends ApiClient {
  _Api({this.fails = false, this.cleared = false});
  final bool fails, cleared;
  final asked = <int>[];
  String formText = 'Papers still to give: GST, PAN';

  @override
  Future<ChatSnapshot> chat({required int have, required int epoch}) async {
    asked.add(have);
    if (fails && have > 0) throw ApiException('no network');
    final all = [_msg('hello'), _msg(formText, form: true), _msg('after')];
    final replace = cleared && have > 0;
    return ChatSnapshot.fromJson({
      'epoch': replace ? 9 : 1,
      'replace': replace,
      'total': all.length,
      'messages': replace ? <Object>[] : all.sublist(have),
      'running': false,
      'label': '',
      'steps': <String>[],
      'queued': 0,
    });
  }
}

void main() {
  test('the message of a closed form is read again', () async {
    final api = _Api();
    final chat = ChatController(api: api);
    await chat.refresh();
    expect(chat.messages[1].text, 'Papers still to give: GST, PAN');

    api.formText = 'Papers still to give: PAN';
    await chat.formChanged(1);
    expect(api.asked, [0, 1]);
    expect(chat.messages.length, 3);
    expect(chat.messages[0].text, 'hello');
    expect(chat.messages[1].text, 'Papers still to give: PAN');
    expect(chat.messages[2].text, 'after');
    chat.dispose();
  });

  test('a failed read leaves the chat as it was', () async {
    final api = _Api(fails: true);
    final chat = ChatController(api: api);
    await chat.refresh();
    api.formText = 'changed';
    await chat.formChanged(1);
    expect(chat.messages.length, 3);
    expect(chat.messages[1].text, 'Papers still to give: GST, PAN');
    expect(chat.error, isNull);
    chat.dispose();
  });

  test('a chat cleared elsewhere is not cut short here', () async {
    final api = _Api(cleared: true);
    final chat = ChatController(api: api);
    await chat.refresh();
    await chat.formChanged(1);
    expect(chat.messages.length, 3);
    chat.dispose();
  });

  test('an index outside the chat asks nothing', () async {
    final api = _Api();
    final chat = ChatController(api: api);
    await chat.refresh();
    await chat.formChanged(7);
    expect(api.asked, [0]);
    chat.dispose();
  });
}
