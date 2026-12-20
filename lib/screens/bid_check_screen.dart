import 'dart:async';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';

import 'package:flutter/material.dart';

import '../models/bid_check.dart';
import '../services/api_client.dart';
import '../theme.dart';
import '../widgets/bid_report_view.dart';
import '../widgets/confirm_logout.dart';
import '../widgets/fix_issues_sheet.dart';
import '../widgets/mitra_header.dart';
import '../l10n/l10n.dart';

/// Kinds of file a tender or a bid can come in (the same list the website accepts).
const bidFileTypes = [
  'zip', 'rar', '7z', 'pdf', 'docx', 'xlsx', 'xls', 'xlsm', 'txt', 'csv', 'html', 'htm',
];

/// Colours of the Bid Check pages: the same soft blue look as the sign-in page.
const _ink = AppColors.navy;
const _muted = AppColors.muted;
const _line = Color(0xFFC9DDF3);
const _tint = Color(0xFFE6F0FC);
const _cardBg = Color(0xF7FFFFFF);
const _cardLine = Color(0xFFDCE9FB);

/// What an account made with a mobile OTP sees: no menu, just the free Bid Check - add the tender, add your bid, check it,
/// then the progress and the report. The check itself runs on the server (the same one the website's Analyze Tender page
/// uses); the files wait there until "Check my bid".
class BidCheckScreen extends StatefulWidget {
  const BidCheckScreen({
    super.key,
    required this.onSignOut,
    this.api,
    this.bubbles = true,
    this.embedded = false,
    this.launch,
    this.account,
  });
  final VoidCallback onSignOut;

  /// The phone number (or email) of the signed-in account, shown in the top row's account button.
  final String? account;

  /// The server client; tests pass their own.
  final ApiClient? api;

  /// Inside the signed-in app's tab bar: the app's own top bar is shown, so no "Tender Mitra / Sign out" header here.
  final bool embedded;

  /// Opens the payment page in the browser; tests pass their own.
  final UrlLauncher? launch;

  /// Whether the soft bubbles float on the page. Tests switch them off (they never stop moving).
  final bool bubbles;

  @override
  State<BidCheckScreen> createState() => _BidCheckScreenState();
}

class _BidCheckScreenState extends State<BidCheckScreen> {
  late final ApiClient _api = widget.api ?? ApiClient();
  BidCheckStatus? _status;
  int _step = 1;
  String? _busy; // "Uploading nit.pdf..."
  String? _error;
  String? _loadError;
  Timer? _timer;
  bool _viewReport = false; // the last result is only shown when asked for, or when a check finishes here
  bool _wasRunning = false;
  String _portal = 'Odisha e-procurement';
  final _tenderId = TextEditingController();

  static const _portals = ['GeM', 'CPPP', 'Odisha e-procurement', 'Another portal'];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tenderId.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final s = await _api.bidCheck();
      if (!mounted) return;
      // A check that was running here and has just finished opens its result by itself.
      final finishedNow = _wasRunning && !s.running && s.report != null;
      _wasRunning = s.running;
      setState(() {
        _status = s;
        _loadError = null;
        if (finishedNow) _viewReport = true;
      });
      _timer?.cancel();
      if (s.running) {
        _timer = Timer.periodic(const Duration(seconds: 2), (_) => _refresh());
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _loadError = e.message);
    }
  }

  Future<void> _pick(String kind) async {
    final List<PlatformFile> picked;
    try {
      picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: bidFileTypes,
      );
    } catch (e) {
      setState(() => _error = tr('Could not open the file picker: {e}', {'e': e}));
      return;
    }
    if (picked.isEmpty) return;
    setState(() => _error = null);
    try {
      for (final f in picked) {
        setState(() => _busy = tr('Uploading {name}...', {'name': f.name}));
        await _api.addBidCheckFile(kind, f.name, await f.readAsBytes());
      }
      await _refresh();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _clearFiles(String kind) async {
    try {
      await _api.clearBidCheckFiles(kind);
      await _refresh();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _next() {
    final s = _status;
    if (s == null || s.tenderFiles.isEmpty) {
      setState(
        () => _error = _tenderId.text.trim().isNotEmpty
            ? 'Fetching a tender by its ID is coming soon. Please upload the tender PDF for now.'
            : 'Upload the tender PDF (NIT, ATC and corrigenda) first.',
      );
      return;
    }
    setState(() {
      _step = 2;
      _error = null;
    });
  }

  Future<void> _check() async {
    final s = _status;
    if (s == null || s.bidFiles.isEmpty) {
      setState(() => _error = 'Upload your bid files first.');
      return;
    }
    setState(() {
      _busy = 'Starting the check...';
      _error = null;
    });
    try {
      await _api.startBidCheck();
      await _refresh();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _again() async {
    try {
      await _api.clearBidCheck();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
      return;
    }
    _timer?.cancel();
    setState(() {
      _step = 1;
      _error = null;
      _viewReport = false;
    });
    await _refresh();
  }

  // ------------------------------------------------------------------ pieces

  Widget _title(String text) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 6),
    child: TrText(
      text,
      style: const TextStyle(
        color: _ink,
        fontWeight: FontWeight.w700,
        fontSize: 15,
      ),
    ),
  );

  Widget _fileList(List<String> names, String kind) => names.isEmpty
      ? const SizedBox.shrink()
      : Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _line),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TrText(
                  names.join('\n'),
                  key: ValueKey('$kind-files'),
                  style: const TextStyle(fontSize: 13, color: _ink),
                ),
              ),
              IconButton(
                tooltip: tr('Remove these files'),
                visualDensity: VisualDensity.compact,
                onPressed: _busy == null ? () => _clearFiles(kind) : null,
                icon: const Icon(Icons.close, size: 18),
              ),
            ],
          ),
        );

  Widget _uploadButton(String kind, String label) => OutlinedButton.icon(
    key: ValueKey('pick-$kind'),
    onPressed: _busy == null ? () => _pick(kind) : null,
    icon: const Icon(Icons.upload_file),
    label: TrText(label),
    style: OutlinedButton.styleFrom(
      foregroundColor: _ink,
      minimumSize: Size.fromHeight(52 * _k),
      side: const BorderSide(color: _ink, width: 1.4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );

  Widget _stepHeader(int step, String heading, String sub) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          if (step == 2)
            TextButton.icon(
              key: const ValueKey('step-back'),
              onPressed: () => setState(() {
                _step = 1;
                _error = null;
              }),
              icon: const Icon(Icons.arrow_back, size: 18, color: AppColors.blue),
              label: const TrText('Back', style: TextStyle(color: AppColors.blue)),
            ),
          const Spacer(),
          TrText('Step {n} of 2', args: {'n': step}, style: const TextStyle(color: _muted)),
        ],
      ),
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: step / 2,
          minHeight: 6,
          color: AppColors.blue,
          backgroundColor: _cardLine,
        ),
      ),
      SizedBox(height: 14 * _k),
      TrText(
        heading,
        style: const TextStyle(
          color: _ink,
          fontSize: 26,
          fontWeight: FontWeight.w800,
          height: 1.15,
        ),
      ),
      SizedBox(height: 6 * _k),
      TrText(sub, style: const TextStyle(color: _muted, fontSize: 15)),
    ],
  );

  Widget _errorText() => _error == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 12),
          child: TrText(
            _error!,
            key: const ValueKey('bid-error'),
            style: const TextStyle(
              color: Color(0xFFB3261E),
              fontWeight: FontWeight.w600,
            ),
          ),
        );

  Widget _stepOne(BidCheckStatus s) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (s.report != null) ...[
        OutlinedButton.icon(
          key: const ValueKey('see-last'),
          onPressed: () => setState(() => _viewReport = true),
          icon: const Icon(Icons.assessment_outlined),
          label: const TrText('See your last result'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.blue,
            minimumSize: Size.fromHeight(46 * _k),
            side: const BorderSide(color: AppColors.blue, width: 1.4),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        SizedBox(height: 12 * _k),
      ],
      _stepHeader(1, 'Add the tender', 'From GeM, CPPP, Odisha e-procurement or any tender site.'),
      SizedBox(height: 14 * _k),
      Container(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14 * _k),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TrText(
              'Option A · Enter tender ID',
              style: TextStyle(fontWeight: FontWeight.w700, color: _ink),
            ),
            SizedBox(height: 10 * _k),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _portal,
              decoration: InputDecoration(labelText: tr('Portal'), isDense: true),
              items: [
                for (final p in _portals) DropdownMenuItem(value: p, child: TrText(p)),
              ],
              onChanged: (v) => setState(() => _portal = v ?? _portal),
            ),
            SizedBox(height: 10 * _k),
            TextField(
              key: const ValueKey('tender-id'),
              controller: _tenderId,
              decoration: InputDecoration(labelText: tr('Tender ID'), isDense: true),
            ),
            SizedBox(height: 8 * _k),
            const TrText(
              'We fetch the NIT and every corrigendum.',
              style: TextStyle(color: _muted, fontSize: 12.5),
            ),
          ],
        ),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 10),
        child: Center(child: TrText('or', style: TextStyle(color: _muted))),
      ),
      const TrText(
        'Option B · Upload tender PDF',
        style: TextStyle(fontWeight: FontWeight.w700, color: _ink),
      ),
      SizedBox(height: 8 * _k),
      _uploadButton('tender', 'Upload tender files'),
      SizedBox(height: 4 * _k),
      const TrText('NIT, ATC and corrigenda', style: TextStyle(color: _muted, fontSize: 12.5)),
      _fileList(s.tenderFiles, 'tender'),
      _errorText(),
      SizedBox(height: 16 * _k),
      FilledButton(
        key: const ValueKey('next'),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.blue,
          foregroundColor: Colors.white,
          minimumSize: Size.fromHeight(52 * _k),
        ),
        onPressed: _busy == null ? _next : null,
        child: const TrText('Next: upload my bid', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      ),
    ],
  );

  Widget _stepTwo(BidCheckStatus s) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _stepHeader(2, 'Upload your technical bid', 'The documents you plan to submit, as they are now.'),
      SizedBox(height: 14 * _k),
      Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 12 * _k),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _line),
        ),
        child: Row(
          children: [
            const Icon(Icons.check, color: Color(0xFF15803D)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const TrText('Tender added', style: TextStyle(fontWeight: FontWeight.w700, color: _ink)),
                  TrText(
                    '{count} file(s) · {names}{more}',
                    args: {
                      'count': s.tenderFiles.length,
                      'names': s.tenderFiles.take(2).join(', '),
                      'more': s.tenderFiles.length > 2
                          ? tr(' + {n} more', {'n': s.tenderFiles.length - 2})
                          : '',
                    },
                    style: const TextStyle(color: _muted, fontSize: 12.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      _title('Upload bid files'),
      _uploadButton('bid', 'Upload bid files'),
      SizedBox(height: 4 * _k),
      const TrText('PDF, scanned copies are fine', style: TextStyle(color: _muted, fontSize: 12.5)),
      _fileList(s.bidFiles, 'bid'),
      SizedBox(height: 14 * _k),
      Container(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14 * _k),
        decoration: BoxDecoration(
          color: _tint,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _line),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lock_outline, color: AppColors.blue, size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: TrText('Your documents stay private', style: TextStyle(color: _ink, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            SizedBox(height: 6),
            TrText(
              'Technical bid only. Never upload your price bid. Files are deleted after the check.',
              style: TextStyle(color: _muted, fontSize: 13.5, height: 1.4),
            ),
          ],
        ),
      ),
      _errorText(),
      SizedBox(height: 16 * _k),
      FilledButton(
        key: const ValueKey('check'),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.blue,
          foregroundColor: Colors.white,
          minimumSize: Size.fromHeight(52 * _k),
        ),
        onPressed: _busy == null ? _check : null,
        child: const TrText('Check my bid', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      ),
    ],
  );

  Widget _progress(BidCheckStatus s) {
    final secs = s.elapsed.floor();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TrText(
          'Analysing your bid...',
          style: const TextStyle(color: _ink, fontSize: 24, fontWeight: FontWeight.w800),
        ),
        SizedBox(height: 8 * _k),
        TrText(
          'Step {stage} of 3 · {word} · {time}',
              args: {
                'stage': s.stage,
                'word': tr(s.stageWord),
                'time': '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}',
              },
          key: const ValueKey('progress-line'),
          style: const TextStyle(color: _muted, fontSize: 15),
        ),
        SizedBox(height: 12 * _k),
        LinearProgressIndicator(
          value: (s.stage / 3) - 0.1,
          minHeight: 8,
          color: AppColors.blue,
          backgroundColor: _cardLine,
        ),
        SizedBox(height: 14 * _k),
        for (final line in s.steps)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: TrText(line, style: const TextStyle(color: _muted, fontSize: 13)),
          ),
        SizedBox(height: 10 * _k),
        const TrText(
          'This takes a couple of minutes. You can close the app - the check keeps running and the result will be here when you come back.',
          style: TextStyle(color: _muted, fontSize: 13),
        ),
      ],
    );
  }

  Widget _card(Widget child) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(16, 4, 16, 24 * _k),
    child: Container(
      padding: EdgeInsets.fromLTRB(18, 14 * _k, 18, 20 * _k),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: _cardLine),
      ),
      child: child,
    ),
  );

  Widget _body() {
    final s = _status;
    if (s == null) {
      if (_loadError != null) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TrText(
                  _loadError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _ink),
                ),
                SizedBox(height: 12 * _k),
                FilledButton(
                  onPressed: _refresh,
                  child: const TrText('Try again'),
                ),
              ],
            ),
          ),
        );
      }
      return const Center(child: CircularProgressIndicator(color: AppColors.blue));
    }
    if (s.running) return _card(_progress(s));
    if (s.report != null && _viewReport) {
      return Container(
        margin: const EdgeInsets.fromLTRB(10, 4, 10, 10),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: _cardBg,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: _cardLine),
        ),
        child: BidReportView(
          report: s.report!,
          onAgain: _again,
          onBack: () => setState(() => _viewReport = false),
          onFix: () => showFixIssuesSheet(context, api: _api, launch: widget.launch),
        ),
      );
    }
    if (s.error.isNotEmpty) {
      return _card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const TrText(
              'The check could not finish',
              style: TextStyle(color: _ink, fontSize: 22, fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 10 * _k),
            TrText(s.error, key: const ValueKey('check-error'), style: const TextStyle(color: Color(0xFFB3261E))),
            SizedBox(height: 16 * _k),
            FilledButton(
              key: const ValueKey('try-again'),
              style: FilledButton.styleFrom(backgroundColor: _ink),
              onPressed: _again,
              child: const TrText('Try again'),
            ),
          ],
        ),
      );
    }
    return _card(_step == 1 ? _stepOne(s) : _stepTwo(s));
  }

  /// How much smaller than normal the page is drawn so it fits a short phone (see build).
  double _k = 1.0;

  @override
  Widget build(BuildContext context) {
    // On a short phone the whole page is drawn smaller (text and gaps), so it fits without scrolling.
    final media = MediaQuery.of(context);
    final room = media.size.height - media.padding.top - media.padding.bottom;
    _k = math.pow(room / 760.0, 1.4).toDouble().clamp(0.55, 1.0);
    return MediaQuery(
      data: media.copyWith(
        textScaler: TextScaler.linear(media.textScaler.scale(1) * _k),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          visualDensity: _k < 0.9 ? VisualDensity.compact : null,
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: MitraBackground(
            animated: widget.bubbles && !widget.embedded,
            child: SafeArea(
              child: Column(
                children: [
                  if (!widget.embedded)
                    MitraHeader(
                      account: widget.account,
                      onSignOut: () => confirmLogout(
                        context,
                        widget.onSignOut,
                        afterOtp: true,
                        checkRunning: _status?.running ?? false,
                        account: widget.account == null ? null : prettyPhone(widget.account!),
                      ),
                    ),
                  if (_busy != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                      child: Row(
                        children: [
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.blue),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TrText(
                              _busy!,
                              key: const ValueKey('busy'),
                              style: const TextStyle(color: _muted),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Expanded(child: _body()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
