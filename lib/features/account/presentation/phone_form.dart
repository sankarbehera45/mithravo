import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/controls.dart';
import '../domain/account.dart';

String accountMessage(AccountIssue issue) => switch (issue) {
  AccountIssue.cancelled => '',
  AccountIssue.phone => 'Check the number and try again.',
  AccountIssue.code => 'That code doesn’t match. Check the SMS and try again.',
  AccountIssue.expired => 'That code has expired. Send a new one.',
  AccountIssue.limited => 'Too many attempts. Please wait a while and retry.',
  AccountIssue.inUse =>
    'This already belongs to another Mithravo account. '
        'Sign out and use it to sign in instead.',
  AccountIssue.disabled => 'This account is paused, so you can’t sign in.',
  AccountIssue.connection => 'Check your connection and try again.',
  AccountIssue.configuration => 'This way to sign in isn’t open yet.',
  AccountIssue.unavailable => 'Something went wrong. Please try again.',
};

/// Asks for a number, then for the code sent to it.
class PhoneForm extends StatefulWidget {
  const PhoneForm(this.account, {super.key, this.onVerified});
  final AccountGateway account;
  final VoidCallback? onVerified;

  @override
  State<PhoneForm> createState() => _PhoneFormState();
}

class _PhoneFormState extends State<PhoneForm> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  String? _sentTo;
  String? _challenge;
  String? _error;
  bool _busy = false;
  bool _canResend = false;
  Timer? _resend;

  @override
  void dispose() {
    _resend?.cancel();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on AccountIssue catch (issue) {
      if (mounted) setState(() => _error = accountMessage(issue));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send(String? phone) async {
    if (phone == null) {
      setState(
        () => _error = 'Enter a 10-digit mobile number, or start with + and your country code.',
      );
      return;
    }
    await _run(() async {
      final challenge = await widget.account.sendCode(phone);
      if (!mounted) return;
      if (challenge == null) {
        widget.onVerified?.call();
        return;
      }
      _resend?.cancel();
      _resend = Timer(const Duration(seconds: 30), () {
        if (mounted) setState(() => _canResend = true);
      });
      setState(() {
        _challenge = challenge;
        _sentTo = phone;
        _canResend = false;
        _code.clear();
      });
    });
  }

  Future<void> _confirm() async {
    if (_code.text.length != 6) {
      setState(() => _error = 'Enter the 6-digit code from the SMS.');
      return;
    }
    await _run(() async {
      await widget.account.confirmCode(_challenge!, _code.text);
      if (mounted) widget.onVerified?.call();
    });
  }

  void _changeNumber() {
    _resend?.cancel();
    setState(() {
      _challenge = null;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_challenge == null) {
      return Column(
        key: const ValueKey('number'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _phone,
            enabled: !_busy,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[\d+\s().-]')),
              LengthLimitingTextInputFormatter(24),
            ],
            decoration: InputDecoration(
              labelText: 'Mobile number',
              helperText: 'Outside India? Start with + and your country code.',
              helperMaxLines: 3,
              errorText: _error,
              errorMaxLines: 4,
            ),
            onSubmitted: (_) => _send(normalisePhone(_phone.text)),
          ),
          const SizedBox(height: Space.lg),
          PrimaryAction(
            _busy ? 'Sending code…' : 'Send code',
            onPressed: _busy ? null : () => _send(normalisePhone(_phone.text)),
          ),
          const SizedBox(height: Space.sm),
          const Text('We’ll send one SMS. Your operator’s rates may apply.'),
        ],
      );
    }
    return Column(
      key: const ValueKey('code'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(liveRegion: true, child: Text('Code sent to $_sentTo')),
        const SizedBox(height: Space.md),
        TextField(
          controller: _code,
          autofocus: true,
          enabled: !_busy,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          decoration: InputDecoration(
            labelText: '6-digit code',
            errorText: _error,
            errorMaxLines: 4,
          ),
          onSubmitted: (_) => _confirm(),
        ),
        const SizedBox(height: Space.lg),
        PrimaryAction(
          _busy ? 'Checking…' : 'Confirm',
          onPressed: _busy ? null : _confirm,
        ),
        const SizedBox(height: Space.sm),
        Wrap(
          children: [
            TextButton(
              onPressed: _busy || !_canResend ? null : () => _send(_sentTo),
              child: Text(
                _canResend ? 'Send a new code' : 'New code in 30 seconds',
              ),
            ),
            TextButton(
              onPressed: _busy ? null : _changeNumber,
              child: const Text('Change number'),
            ),
          ],
        ),
      ],
    );
  }
}
