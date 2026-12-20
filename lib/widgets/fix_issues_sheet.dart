import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/l10n.dart';
import '../models/bid_check.dart';
import '../screens/fix_form_screen.dart';
import '../services/api_client.dart';
import '../theme.dart';

/// Opens a web address; false when the phone could not. Tests pass their own.
typedef UrlLauncher = Future<bool> Function(Uri url);

Future<bool> openInBrowser(Uri url) =>
    launchUrl(url, mode: LaunchMode.externalApplication);

/// Fix issues, step one: the price and paying for it. The payment page is Razorpay's own page, opened in the browser;
/// the server makes it and later asks Razorpay whether it is paid (the phone never holds a key).
Future<void> showFixIssuesSheet(
  BuildContext context, {
  required ApiClient api,
  UrlLauncher? launch,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => FixIssuesSheet(api: api, launch: launch ?? openInBrowser),
);

class FixIssuesSheet extends StatefulWidget {
  const FixIssuesSheet({super.key, required this.api, required this.launch});
  final ApiClient api;
  final UrlLauncher launch;

  @override
  State<FixIssuesSheet> createState() => _FixIssuesSheetState();
}

class _FixIssuesSheetState extends State<FixIssuesSheet>
    with WidgetsBindingObserver {
  FixStatus? _status;
  String? _loadError;
  String? _error;
  String? _linkId;
  String? _url;
  bool _busy = false;
  bool _notYet = false;
  Timer? _poll; // while the payment page is open: look for the payment quietly
  bool _polling = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    _poll?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Coming back from the browser: look at the payment by itself.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _linkId != null &&
        _status?.paid != true &&
        !_busy) {
      _check(manual: false);
    }
  }

  String _message(Object e) =>
      e is ApiException ? e.message : 'Could not reach the server. Please try again.';

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final s = await widget.api.fixStatus();
      if (mounted) setState(() => _status = s);
    } catch (e) {
      if (mounted) setState(() => _loadError = _message(e));
    }
  }

  Future<void> _pay() async {
    setState(() {
      _busy = true;
      _error = null;
      _notYet = false;
    });
    try {
      final link = await widget.api.fixPay();
      if (link.paid) {
        await _load();
        return;
      }
      _linkId = link.id;
      _startPolling();
      _url = link.url;
      final opened = await widget.launch(Uri.parse(link.url));
      if (!opened && mounted) {
        setState(() => _error = 'Could not open the payment page. Please try again.');
      }
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Closes this sheet and opens the form page (the server reads the bid and makes the form there).
  void _openForm() {
    final nav = Navigator.of(context);
    nav.pop();
    nav.push(MaterialPageRoute<void>(builder: (_) => FixFormScreen(api: widget.api)));
  }

  Future<void> _reopen() async {
    final url = _url;
    if (url == null) return;
    final opened = await widget.launch(Uri.parse(url));
    if (!opened && mounted) {
      setState(() => _error = 'Could not open the payment page. Please try again.');
    }
  }

  void _startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(seconds: 4), (_) => _quietCheck());
  }

  /// Asks the server whether the payment is in, without any spinner or message.
  Future<void> _quietCheck() async {
    if (!mounted || _linkId == null || _busy || _polling) return;
    if (_status?.paid == true) {
      _poll?.cancel();
      return;
    }
    _polling = true;
    try {
      final s = await widget.api.fixConfirm(_linkId);
      if (mounted && s.paid) {
        _poll?.cancel();
        setState(() {
          _status = s;
          _notYet = false;
        });
      }
    } catch (_) {
      // a lost connection is fine: the next look tries again
    } finally {
      _polling = false;
    }
  }

  Future<void> _check({required bool manual}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final s = await widget.api.fixConfirm(_linkId);
      if (mounted) {
        setState(() {
          _status = s;
          _notYet = manual && !s.paid;
        });
      }
    } catch (e) {
      if (mounted && manual) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _note(String text, {Color color = AppColors.muted, Key? key}) =>
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: TrText(text, key: key, style: TextStyle(color: color, fontSize: 13.5, height: 1.4)),
      );

  Widget _body(FixStatus s) {
    if (!s.hasReport) return _note('There is no bid check to fix yet.');
    if (s.paid) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const TrText(
            'Payment received.',
            key: ValueKey('fix-paid'),
            style: TextStyle(color: Color(0xFF15803D), fontWeight: FontWeight.w800, fontSize: 16),
          ),
          _note('Fix issues is paid for this bid check. Next the app reads your bid and makes your form.', color: AppColors.ink),
          const SizedBox(height: 14),
          FilledButton(
            key: const ValueKey('fix-continue'),
            onPressed: _openForm,
            child: const TrText('Continue'),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TrText(
          'Fix issues is {price} for this bid check (GST included). Checking your bid stays free.',
          args: {'price': s.priceText},
          style: const TextStyle(fontSize: 15, height: 1.4),
        ),
        if (s.testMode)
          _note(
            'TEST MODE: no real money is taken. On the payment page use the Indian test card 5267 3181 8797 5449 (any future date, any CVV, any OTP), or choose Netbanking or Wallet and press Success.',
            color: const Color(0xFFC2410C),
            key: const ValueKey('fix-test'),
          ),
        if (!s.configured)
          _note('Payment is not set up yet. Please contact support.', color: const Color(0xFFDC2626), key: const ValueKey('fix-not-set-up'))
        else ...[
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('fix-pay'),
            onPressed: _busy ? null : _pay,
            child: _busy && _linkId == null
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : TrText('Pay {price}', args: {'price': s.priceText}),
          ),
          if (_linkId != null) ...[
            _note('The payment page opened in your browser. After you pay, the app comes back by itself.'),
            const SizedBox(height: 10),
            OutlinedButton(
              key: const ValueKey('fix-check'),
              onPressed: _busy ? null : () => _check(manual: true),
              child: const TrText('I have paid - check'),
            ),
            TextButton(
              key: const ValueKey('fix-reopen'),
              onPressed: _busy ? null : _reopen,
              child: const TrText('Open the payment page again'),
            ),
          ],
          if (_notYet)
            _note(
              'The payment is not showing as paid yet. If you have just paid, wait a few seconds and press again.',
              key: const ValueKey('fix-not-yet'),
            ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = _status;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const TrText('Fix issues', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            if (_loadError != null) ...[
              _note(_loadError!, color: const Color(0xFFDC2626), key: const ValueKey('fix-load-error')),
              TextButton(
                key: const ValueKey('fix-retry'),
                onPressed: _load,
                child: const TrText('Try again'),
              ),
            ] else if (s == null)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator(key: ValueKey('fix-loading'))),
              )
            else
              _body(s),
            if (_error != null) _note(_error!, color: const Color(0xFFDC2626), key: const ValueKey('fix-error')),
            const SizedBox(height: 8),
            TextButton(
              key: const ValueKey('fix-close'),
              onPressed: () => Navigator.of(context).pop(),
              child: const TrText('Close'),
            ),
          ],
        ),
      ),
    );
  }
}
