import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../config.dart';
import '../l10n/lang.dart';
import '../models/activity.dart';
import '../models/bid_check.dart';
import '../models/chat.dart';
import '../models/fix_flow.dart';
import '../models/signup.dart';
import '../models/tender.dart';

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Talks to the Tender Mitra backend, proving who we are with the Firebase login token.
class ApiClient {
  /// One request. `auth: false` is for the few public calls (sign-up help, reading sign-up documents).
  /// Returns the response once it is a success; any failure becomes an [ApiException].
  Future<http.Response> _request(
    String method,
    String path, {
    Uint8List? body,
    String contentType = 'application/octet-stream',
    bool auth = true,
    Duration timeout = const Duration(seconds: 60),
  }) async {
    final request = http.Request(method, Uri.parse('$apiBaseUrl$path'));
    // Lets the server answer (for example the AI agent) in the language the person chose.
    request.headers['Accept-Language'] = Lang.current.code;
    if (auth) {
      final token = await FirebaseAuth.instance.currentUser?.getIdToken();
      if (token == null) {
        throw ApiException('You are logged out. Please log in again.');
      }
      request.headers['Authorization'] = 'Bearer $token';
    }
    if (body != null) {
      request.headers['Content-Type'] = contentType;
      request.bodyBytes = body;
    }
    final http.Response res;
    try {
      res = await http.Response.fromStream(
        await request.send().timeout(timeout),
      );
    } catch (_) {
      throw ApiException(
        tr('Could not reach the Tender Mitra server ({apiBaseUrl}). Is it running?', {'apiBaseUrl': apiBaseUrl}),
      );
    }
    if (res.statusCode != 200) {
      Object? decoded;
      try {
        decoded = res.body.isEmpty
            ? null
            : jsonDecode(utf8.decode(res.bodyBytes));
      } catch (_) {}
      final detail = decoded is Map ? decoded['detail'] : null;
      throw ApiException(
        detail is String ? detail : tr('Server error ({statusCode}).', {'statusCode': res.statusCode}),
      );
    }
    return res;
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Uint8List? body,
    String contentType = 'application/octet-stream',
    bool auth = true,
    Duration timeout = const Duration(seconds: 60),
  }) async {
    final res = await _request(
      method,
      path,
      body: body,
      contentType: contentType,
      auth: auth,
      timeout: timeout,
    );
    final decoded = res.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(utf8.decode(res.bodyBytes));
    return decoded as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> _json(
    String method,
    String path,
    Object payload, {
    bool auth = true,
    Duration timeout = const Duration(seconds: 60),
  }) => _send(
    method,
    path,
    body: Uint8List.fromList(utf8.encode(jsonEncode(payload))),
    contentType: 'application/json',
    auth: auth,
    timeout: timeout,
  );

  Future<TenderFeed> tenders() async =>
      TenderFeed.fromJson(await _send('GET', '/api/tenders'));

  /// Saves the letterhead on the server (a PDF is converted into a Word letterhead there).
  /// Returns the saved file name.
  Future<String> saveLetterhead(String name, Uint8List data) async {
    final res = await _send(
      'PUT',
      '/api/letterhead?name=${Uri.encodeQueryComponent(name)}',
      body: data,
      timeout: const Duration(minutes: 3),
    );
    return '${res['name']}';
  }

  /// The signatory's name as read from the signature picture, or '' when it can't be read.
  Future<String> readSignatureName(Uint8List image) async {
    final res = await _send(
      'POST',
      '/api/signature-name',
      body: image,
      timeout: const Duration(seconds: 90),
    );
    return '${res['name'] ?? ''}';
  }

  // ---------------------------------------------------------------- sign-up

  /// Company details read out of the sign-up documents (only values that pass the format checks), plus a
  /// note to show when the documents could not be read. Works before the account exists.
  Future<({Map<String, dynamic> values, String note})> autofill(
    List<PickedFile> files,
  ) async {
    final res = await _json(
      'POST',
      '/api/signup/autofill',
      {
        'files': [
          for (final f in files)
            {'name': f.name, 'data': base64Encode(f.bytes)},
        ],
      },
      auth: false,
      timeout: const Duration(minutes: 2),
    );
    return (
      values: Map<String, dynamic>.from(res['values'] as Map? ?? {}),
      note: '${res['note'] ?? ''}',
    );
  }

  /// Saves the company record. The server writes it (and sets the new account to "pending").
  Future<void> saveSignupProfile(Map<String, dynamic> details) => _json(
    'POST',
    '/api/signup/profile',
    details,
    timeout: const Duration(seconds: 90),
  );

  /// Asks the server to analyse the uploaded documents in the background (best effort).
  Future<void> startIndexing() => _send('POST', '/api/signup/index');

  /// "Help me prepare my documents" request from someone who has none yet. No account is created for it.
  Future<void> saveLead(Map<String, dynamic> lead) =>
      _json('POST', '/api/leads', lead, auth: false);

  // ------------------------------------------------- mobile OTP and the free Bid Check

  /// Sends an OTP to the mobile number. Returns the number as the server shows it ("+91 98765 43210") and whether
  /// the number already has an account (then the company name is not needed again).
  Future<({String phone, bool returning})> requestOtp(String phone) async {
    final res = await _json('POST', '/api/otp/request', {
      'phone': phone,
    }, auth: false);
    return (phone: '${res['phone'] ?? phone}', returning: res['returning'] == true);
  }

  /// Checks the OTP. The first time a number signs in its account is made (with this company name). Returns the
  /// Firebase custom token the phone signs in with.
  Future<String> verifyOtp(String phone, String code, String company) async {
    final res = await _json('POST', '/api/otp/verify', {
      'phone': phone,
      'code': code,
      'company_name': company,
    }, auth: false, timeout: const Duration(seconds: 90));
    return '${res['token']}';
  }

  /// Does this number already have an account? (No SMS is sent.) Returns the number as the server shows it
  /// ("+91 98765 43210") and whether it is a returning number (then the company name is not needed again).
  Future<({String phone, bool returning})> checkPhone(String phone) async {
    final res = await _json('POST', '/api/phone/check', {
      'phone': phone,
    }, auth: false);
    return (phone: '${res['phone'] ?? phone}', returning: res['returning'] == true);
  }

  /// Signs in after Firebase has confirmed the number on the phone: [proof] is Firebase's ID token. The first time a
  /// number signs in its account is made (with this company name). Returns the Firebase custom token to sign in with.
  Future<String> verifyPhone(String phone, String proof, String company) async {
    final res = await _json('POST', '/api/phone/verify', {
      'phone': phone,
      'id_token': proof,
      'company_name': company,
    }, auth: false, timeout: const Duration(seconds: 90));
    return '${res['token']}';
  }

  Future<BidCheckStatus> bidCheck() async =>
      BidCheckStatus.fromJson(await _send('GET', '/api/bid-check'));

  /// Adds one file to the check ([kind] is 'tender' or 'bid'). Returns the status with the files added so far.
  Future<void> addBidCheckFile(String kind, String name, Uint8List data) =>
      _send(
        'PUT',
        '/api/bid-check/files?kind=$kind&name=${Uri.encodeQueryComponent(name)}',
        body: data,
        timeout: const Duration(minutes: 3),
      );

  Future<void> clearBidCheckFiles(String kind) =>
      _send('DELETE', '/api/bid-check/files?kind=$kind');

  Future<void> startBidCheck() => _send('POST', '/api/bid-check/start');

  Future<void> clearBidCheck() => _send('POST', '/api/bid-check/clear');

  // ---------------------------------------------------------------- Fix issues: paying for it

  /// The price and whether the current check is paid for.
  Future<FixStatus> fixStatus() async =>
      FixStatus.fromJson(await _send('GET', '/api/bid-check/fix'));

  /// Makes the payment page for the current check (the server holds the Razorpay keys, never the phone).
  Future<FixLink> fixPay() async =>
      FixLink.fromJson(await _send('POST', '/api/bid-check/fix/pay'));

  /// Asks the server to check a payment ([id] is the link from [fixPay]; none = just read what is saved).
  Future<FixStatus> fixConfirm([String? id]) async => FixStatus.fromJson(
    await _json('POST', '/api/bid-check/fix/confirm', {'id': id ?? ''}),
  );

  // ---------------------------------------------------------------- Fix issues: the form

  Future<FixFlow> fixFlow() async =>
      FixFlow.fromJson(await _send('GET', '/api/bid-check/fix/flow'));

  /// Reads the bid and makes the form (runs on the server; poll [fixFlow] while it works).
  Future<FixFlow> fixFlowStart() async =>
      FixFlow.fromJson(await _send('POST', '/api/bid-check/fix/flow/start'));

  /// Whose bid it is when the bid names another firm: 'own' (the saved company) or 'client'.
  Future<FixFlow> fixFlowFirm(String firm) async =>
      FixFlow.fromJson(await _json('POST', '/api/bid-check/fix/flow/firm', {'firm': firm}));

  /// "Change whose bid this is": the question is asked again (the answer given before stays until the bidder answers).
  Future<FixFlow> fixFlowAskFirm() async =>
      FixFlow.fromJson(await _send('POST', '/api/bid-check/fix/flow/firm/ask'));

  /// Keeps the typed details ({detail name: text, or rows for a list}).
  Future<FixFlow> fixFlowValues(Map<String, Object> values) async =>
      FixFlow.fromJson(await _json('PUT', '/api/bid-check/fix/flow/values', {'values': values}));

  /// How the EMD of this tender is covered: 'exempt' (exemption claimed) or 'paid'.
  Future<FixFlow> fixEmd(String choice) async =>
      FixFlow.fromJson(await _json('PUT', '/api/bid-check/fix/flow/emd', {'choice': choice}));

  /// The other company papers ticked (file names): they are added at the end of the bid.
  Future<FixFlow> fixExtra(List<String> names) async =>
      FixFlow.fromJson(await _json('PUT', '/api/bid-check/fix/flow/extra', {'names': names}));

  /// The work orders ticked (file names): they go into the bid with the experience paper.
  Future<FixFlow> fixWorks(List<String> names) async =>
      FixFlow.fromJson(await _json('PUT', '/api/bid-check/fix/flow/works', {'names': names}));

  /// "Not now": forgets the progress of this fix.
  Future<FixFlow> fixFlowReset() async =>
      FixFlow.fromJson(await _send('POST', '/api/bid-check/fix/flow/reset'));

  // ---------------------------------------------------------------- Fix issues: the papers

  Future<List<SavedDoc>> fixSaved() async {
    final res = await _send('GET', '/api/bid-check/fix/flow/saved');
    return [for (final d in (res['saved'] as List?) ?? const []) SavedDoc.fromJson(d as Map<String, dynamic>)];
  }

  /// Uploads a file for paper [i] (the server saves it, reads its number and validity: it can take a while).
  Future<FixFlow> fixPaperFile(int i, String name, Uint8List data) async => FixFlow.fromJson(
    await _send(
      'PUT',
      '/api/bid-check/fix/flow/paper/$i/file?name=${Uri.encodeQueryComponent(name)}',
      body: data,
      timeout: const Duration(minutes: 3),
    ),
  );

  Future<FixFlow> fixPaperSaved(int i, String id) async =>
      FixFlow.fromJson(await _json('POST', '/api/bid-check/fix/flow/paper/$i/saved', {'id': id}));

  Future<FixFlow> fixPaperNa(int i, bool on) async =>
      FixFlow.fromJson(await _json('POST', '/api/bid-check/fix/flow/paper/$i/na', {'on': on}));

  Future<FixFlow> fixPaperChange(int i) async =>
      FixFlow.fromJson(await _send('POST', '/api/bid-check/fix/flow/paper/$i/change'));

  Future<MatrixStart> fixMatrixStart(int i) async =>
      MatrixStart.fromJson(await _send('GET', '/api/bid-check/fix/flow/paper/$i/matrix'));

  Future<FixFlow> fixMatrixMake(int i, List<List<String>> rows) async => FixFlow.fromJson(
    await _json('POST', '/api/bid-check/fix/flow/paper/$i/matrix', {'rows': rows}, timeout: const Duration(minutes: 2)),
  );

  // ---------------------------------------------------------------- Fix issues: save, Update my bid

  Future<FixCheck> fixCheck() async => FixCheck.fromJson(await _send('GET', '/api/bid-check/fix/flow/check'));

  Future<FixFlow> fixSave({bool anyway = false}) async =>
      FixFlow.fromJson(await _json('POST', '/api/bid-check/fix/flow/save', {'anyway': anyway}));

  Future<FixFlow> fixReopen() async => FixFlow.fromJson(await _send('POST', '/api/bid-check/fix/flow/reopen'));

  Future<FixUpdate> fixUpdate() async => FixUpdate.fromJson(await _send('GET', '/api/bid-check/fix/flow/update'));

  /// The bid's own file, given again when the app no longer holds it.
  Future<FixUpdate> fixUpdateFile(String name, Uint8List data) async => FixUpdate.fromJson(
    await _send(
      'PUT',
      '/api/bid-check/fix/flow/update/file?name=${Uri.encodeQueryComponent(name)}',
      body: data,
      timeout: const Duration(minutes: 3),
    ),
  );

  Future<FixUpdate> fixUpdateWord(String file) async =>
      FixUpdate.fromJson(await _json('POST', '/api/bid-check/fix/flow/update/word', {'file': file}));

  Future<FixUpdate> fixUpdatePdf(String file, List<String> chosen) async => FixUpdate.fromJson(
    await _json('POST', '/api/bid-check/fix/flow/update/pdf', {'file': file, 'chosen': chosen}),
  );

  /// The blanks the update had no detail for: {number as text: what was typed}.
  Future<FixUpdate> fixUpdateLeft(Map<String, String> answers) async => FixUpdate.fromJson(
    await _json('POST', '/api/bid-check/fix/flow/update/left', {'answers': answers}, timeout: const Duration(minutes: 2)),
  );

  Future<FixUpdate> fixUpdateReset() async =>
      FixUpdate.fromJson(await _send('POST', '/api/bid-check/fix/flow/update/reset'));

  Future<FixDownload> fixUpdateDownload() async {
    final res = await _request('GET', '/api/bid-check/fix/flow/update/download', timeout: const Duration(minutes: 3));
    return FixDownload(res.headers['x-file-name'] ?? 'bid', res.bodyBytes);
  }

  // ---------------------------------------------------------------- Fix issues: Create new bid

  Future<FixNewBid> fixNewBid() async => FixNewBid.fromJson(await _send('GET', '/api/bid-check/fix/flow/newbid'));

  Future<FixNewBid> fixNewBidCompany(Map<String, String> details) async =>
      FixNewBid.fromJson(await _json('POST', '/api/bid-check/fix/flow/newbid/company', {'details': details}, timeout: const Duration(seconds: 90)));

  /// A mobile-number account: the saved company details go to the administrator for approval (the step then is "waiting").
  Future<FixNewBid> fixNewBidSend() async =>
      FixNewBid.fromJson(await _send('POST', '/api/bid-check/fix/flow/newbid/send', timeout: const Duration(seconds: 90)));

  /// Starts the drafting. The step is "papers" when papers must be given as files first (the form opens again).
  Future<FixNewBid> fixNewBidStart() async =>
      FixNewBid.fromJson(await _send('POST', '/api/bid-check/fix/flow/newbid/start', timeout: const Duration(minutes: 2)));

  Future<FixNewBid> fixNewBidLeft(Map<String, String> answers) async => FixNewBid.fromJson(
    await _json('POST', '/api/bid-check/fix/flow/newbid/left', {'answers': answers}, timeout: const Duration(minutes: 2)),
  );

  Future<FixNewBid> fixNewBidReset() async => FixNewBid.fromJson(await _send('POST', '/api/bid-check/fix/flow/newbid/reset'));

  /// The new bid as one file: Word, or - with [pdf] - the same bid as PDF.
  Future<FixDownload> fixNewBidDownload({bool pdf = false}) async {
    final res = await _request('GET', '/api/bid-check/fix/flow/newbid/download${pdf ? '?pdf=true' : ''}', timeout: const Duration(minutes: 5));
    return FixDownload(res.headers['x-file-name'] ?? 'bid', res.bodyBytes);
  }

  /// The file choice of the new bid: any of 'mode' ('one' / 'separate'), 'mb', 'pages', 'placing' {paper id: box key}.
  Future<FixNewBid> fixNewBidFiles(Map<String, Object> choice) async =>
      FixNewBid.fromJson(await _json('PUT', '/api/bid-check/fix/flow/newbid/files', choice));

  /// Makes the separate files with the limits kept; the answer lists each file with its size, pages and box.
  Future<NewBidFilesMade> fixNewBidFilesPrepare() async => NewBidFilesMade.fromJson(
    await _send('POST', '/api/bid-check/fix/flow/newbid/files/prepare', timeout: const Duration(minutes: 5)),
  );

  Future<FixDownload> fixNewBidFilesDownload() async {
    final res = await _request('GET', '/api/bid-check/fix/flow/newbid/files/download', timeout: const Duration(minutes: 5));
    return FixDownload(res.headers['x-file-name'] ?? 'Bid_Files.zip', res.bodyBytes);
  }

  // ---------------------------------------------------------------- AI Analysis chat

  /// The conversation after message `have` (all of it when the chat was cleared) and what is running now.
  Future<ChatSnapshot> chat({required int have, required int epoch}) async =>
      ChatSnapshot.fromJson(
        await _send('GET', '/api/chat?have=$have&epoch=$epoch'),
      );

  Future<void> chatAsk({String? text, bool best = false}) =>
      _json('POST', '/api/chat/ask', {'text': text, 'best': best});

  /// `force` is "Run anyway": skips the warning about a tender that looks wrong for the company.
  /// `form`: this app shows the bidder's form - bid documents are then drafted only after the form is sent.
  Future<void> chatBid(
    String job,
    int index,
    List<String> refs, {
    bool force = false,
    bool form = false,
  }) => _json('POST', '/api/chat/bid', {
    'job': job,
    'index': index,
    'refs': refs,
    'force': force,
    'form': form,
  });

  /// "Want to bid on this tender?" on the Dashboard: the server puts the tender into the chat (no AI) and says which
  /// message carries it, so the chat's own bid buttons work on it.
  Future<(int, String)> chatPick(String id) async {
    final r = await _json('POST', '/api/chat/pick', {'id': id});
    final index = r['index'];
    return (index is int ? index : -1, '${r['ref'] ?? id}');
  }

  // ---- the bid documents of chat message [index]: separate PDF files for the portal's upload boxes

  /// The choice as kept: the two limits, the tender's boxes and where each paper goes.
  Future<NewBidFiles> chatFiles(int index) async =>
      NewBidFiles.fromJson(await _send('GET', '/api/chat/files?index=$index'));

  /// Any of 'mode', 'mb', 'pages', 'placing' {paper id: box key}.
  Future<NewBidFiles> chatFilesSet(int index, Map<String, Object> choice) async =>
      NewBidFiles.fromJson(await _json('PUT', '/api/chat/files?index=$index', choice));

  Future<NewBidFilesMade> chatFilesPrepare(int index) async => NewBidFilesMade.fromJson(
    await _send('POST', '/api/chat/files/prepare?index=$index', timeout: const Duration(minutes: 5)),
  );

  Future<FixDownload> chatFilesDownload(int index) async {
    final res = await _request('GET', '/api/chat/files/download?index=$index', timeout: const Duration(minutes: 5));
    return FixDownload(res.headers['x-file-name'] ?? 'Bid_Files.zip', res.bodyBytes);
  }

  Future<void> chatStop() => _send('POST', '/api/chat/stop');

  Future<void> chatClear() => _send('DELETE', '/api/chat');

  /// The rows of "History": one for each tender worked on in the chat.
  Future<List<ChatThreadRow>> chatHistory() async {
    final got = await _send('GET', '/api/chat/history');
    return [
      for (final r in (got['rows'] as List? ?? const []))
        ChatThreadRow.fromJson(Map<String, dynamic>.from(r as Map)),
    ];
  }

  /// Delete the ticked threads of the chat (their messages and the files made in them). Cannot be undone.
  Future<void> chatHistoryDelete(List<String> labels) =>
      _json('POST', '/api/chat/history/delete', {'labels': labels});

  /// The Word / Excel file for an answer, built on the server (letterhead, signature, seal, enclosures).
  /// With [pdf]: the bid documents as PDF in place of Word.
  Future<ChatDownload> chatExport(int index, {bool pdf = false}) async {
    final res = await _request(
      'GET',
      '/api/chat/export?index=$index${pdf ? '&pdf=true' : ''}',
      timeout: const Duration(minutes: 3),
    );
    var attached = <String>[], missing = <String>[], name = 'bid.docx';
    try {
      final info = jsonDecode(
        Uri.decodeComponent(res.headers['x-export-info'] ?? '{}'),
      ) as Map;
      attached = [for (final a in info['attached'] as List? ?? []) '$a'];
      missing = [for (final a in info['missing'] as List? ?? []) '$a'];
      name = '${info['name'] ?? name}';
    } catch (_) {}
    return ChatDownload(name, res.bodyBytes, attached, missing);
  }

  // ---------------------------------------------------------------- Agent Activity and Reports

  /// The company's AI agent runs, newest first.
  Future<List<AgentRun>> activity() async {
    final res = await _send('GET', '/api/activity');
    return [
      for (final r in (res['runs'] as List? ?? const []))
        AgentRun.fromJson(Map<String, dynamic>.from(r as Map)),
    ];
  }

  /// A report workbook ("market", "pipeline" or "usage") built on the server, as on the website.
  Future<ReportFile> reportFile(String kind) async {
    final res = await _request(
      'GET',
      '/api/reports/$kind',
      timeout: const Duration(minutes: 2),
    );
    final name = RegExp(r'filename="?([^";]+)"?')
        .firstMatch(res.headers['content-disposition'] ?? '')
        ?.group(1);
    return ReportFile(name ?? '$kind.xlsx', res.bodyBytes);
  }

  // ---------------------------------------------------------------- tender source / BidAssist token

  Future<TenderStatus> tenderStatus() async => TenderStatus.fromJson(
    await _send('GET', '/api/tender-status', timeout: const Duration(seconds: 90)),
  );

  /// Administrators: use BidAssist ('bidassist_api') or TenderDetail ('tenderdetail') for everyone.
  Future<TenderStatus> setTenderSource(String source) async =>
      TenderStatus.fromJson(await _json('POST', '/api/admin/source', {'source': source}));

  /// Administrators: checks the pasted BidAssist token and keeps it when it works. Returns the server's message.
  Future<String> saveBidAssistToken(String token) async {
    final res = await _json(
      'POST',
      '/api/admin/token',
      {'token': token},
      timeout: const Duration(seconds: 90),
    );
    return '${res['message'] ?? 'Token saved.'}';
  }

  Future<TenderStatus> checkBidAssistToken() async => TenderStatus.fromJson(
    await _send('POST', '/api/admin/token/check', timeout: const Duration(seconds: 90)),
  );

  Future<TenderStatus> removeBidAssistToken() async =>
      TenderStatus.fromJson(await _send('DELETE', '/api/admin/token'));

  // ---------------------------------------------------------------- tender documents

  /// The files of a BidAssist tender as one ZIP, fetched by the server (the link itself needs a token).
  Future<Uint8List> tenderDocuments(String link) async =>
      (await _request(
        'GET',
        '/api/tender-documents?link=${Uri.encodeQueryComponent(link)}',
        timeout: const Duration(minutes: 3),
      )).bodyBytes;

  // ---------------------------------------------------------------- live tender search

  /// One page of the live BidAssist search. `page` counts from 1; no `states` means all India.
  Future<LivePage> liveTenders({
    String q = '',
    List<String> states = const [],
    List<String> kinds = const [], // WORKS / SERVICES / GOODS / AUCTION
    String dueFrom = '', // bid deadline range, yyyy-mm-dd
    String dueTo = '',
    String postedFrom = '', // posting date range, yyyy-mm-dd
    String postedTo = '',
    int days = 90,
    String sort = 'Closing soonest',
    int page = 1,
    int size = 10,
  }) async {
    final query = Uri(
      queryParameters: {
        'q': q,
        if (states.isNotEmpty) 'state': states, // repeated: ?state=Odisha&state=Kerala
        if (kinds.isNotEmpty) 'kind': kinds,
        if (dueFrom.isNotEmpty) 'due_from': dueFrom,
        if (dueTo.isNotEmpty) 'due_to': dueTo,
        if (postedFrom.isNotEmpty) 'posted_from': postedFrom,
        if (postedTo.isNotEmpty) 'posted_to': postedTo,
        'days': '$days',
        'sort': sort,
        'page': '$page',
        'size': '$size',
      },
    ).query;
    return LivePage.fromJson(
      await _send(
        'GET',
        '/api/tenders/live?$query',
        timeout: const Duration(seconds: 90),
      ),
    );
  }
}

/// The bidder's form of a "Create bid documents" message in the chat. It answers the SAME calls as the Fix issues form
/// ([ApiClient.fixFlow], [ApiClient.fixFlowValues], the papers, [ApiClient.fixCheck] ...), so the form screen works on
/// either; here they go to the routes of chat message [index]. [fixSave] SENDS the form: the drafting then runs in the
/// chat. What only Fix issues has (start, the firm question, reset, reopen) just reads the form again.
class ChatFormApi extends ApiClient {
  ChatFormApi(this.index, {this.again = false});
  final int index;

  /// "Open the form again" under drafted bid documents: the sent form is read ready to be changed, and [fixSave]
  /// creates the documents once more.
  final bool again;

  String get _base => '/api/chat/form/$index';

  @override
  Future<FixFlow> fixFlow() async =>
      FixFlow.fromJson(again ? await _send('POST', '$_base/again') : await _send('GET', _base));

  @override
  Future<FixFlow> fixFlowStart() => fixFlow();

  @override
  Future<FixFlow> fixFlowFirm(String firm) => fixFlow();

  @override
  Future<FixFlow> fixFlowAskFirm() => fixFlow();

  @override
  Future<FixFlow> fixFlowReset() => fixFlow();

  @override
  Future<FixFlow> fixReopen() => fixFlow();

  @override
  Future<FixFlow> fixFlowValues(Map<String, Object> values) async =>
      FixFlow.fromJson(await _json('PUT', '$_base/values', {'values': values}));

  @override
  Future<FixFlow> fixEmd(String choice) async => FixFlow.fromJson(await _json('PUT', '$_base/emd', {'choice': choice}));

  @override
  Future<FixFlow> fixExtra(List<String> names) async => FixFlow.fromJson(await _json('PUT', '$_base/extra', {'names': names}));

  @override
  Future<FixFlow> fixWorks(List<String> names) async => FixFlow.fromJson(await _json('PUT', '$_base/works', {'names': names}));

  @override
  Future<List<SavedDoc>> fixSaved() async {
    final res = await _send('GET', '$_base/saved');
    return [for (final d in (res['saved'] as List?) ?? const []) SavedDoc.fromJson(d as Map<String, dynamic>)];
  }

  @override
  Future<FixFlow> fixPaperFile(int i, String name, Uint8List data) async => FixFlow.fromJson(
    await _send(
      'PUT',
      '$_base/paper/$i/file?name=${Uri.encodeQueryComponent(name)}',
      body: data,
      timeout: const Duration(minutes: 3),
    ),
  );

  @override
  Future<FixFlow> fixPaperSaved(int i, String id) async => FixFlow.fromJson(await _json('POST', '$_base/paper/$i/saved', {'id': id}));

  @override
  Future<FixFlow> fixPaperNa(int i, bool on) async => FixFlow.fromJson(await _json('POST', '$_base/paper/$i/na', {'on': on}));

  @override
  Future<FixFlow> fixPaperChange(int i) async => FixFlow.fromJson(await _send('POST', '$_base/paper/$i/change'));

  @override
  Future<MatrixStart> fixMatrixStart(int i) async => MatrixStart.fromJson(await _send('GET', '$_base/paper/$i/matrix'));

  @override
  Future<FixFlow> fixMatrixMake(int i, List<List<String>> rows) async => FixFlow.fromJson(
    await _json('POST', '$_base/paper/$i/matrix', {'rows': rows}, timeout: const Duration(minutes: 2)),
  );

  @override
  Future<FixCheck> fixCheck() async => FixCheck.fromJson(await _send('GET', '$_base/check'));

  @override
  Future<FixFlow> fixSave({bool anyway = false}) async =>
      FixFlow.fromJson(await _json('POST', '$_base/send', {'anyway': anyway, if (again) 'again': true}, timeout: const Duration(seconds: 90)));
}
