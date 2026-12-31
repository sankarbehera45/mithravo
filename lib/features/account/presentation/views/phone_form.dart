import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/brand.dart';
import '../../../../core/widgets/controls.dart';
import '../../domain/account.dart';
import '../view_models/phone_view_model.dart';

/// Asks for a number, then for the code sent to it.
class PhoneForm extends StatefulWidget {
  const PhoneForm(this.account, {super.key, this.onVerified});
  final AccountGateway account;
  final VoidCallback? onVerified;

  @override
  State<PhoneForm> createState() => _PhoneFormState();
}

class _PhoneFormState extends State<PhoneForm> {
  late final _model = PhoneViewModel(widget.account);
  final _phone = TextEditingController();
  final _code = TextEditingController();

  @override
  void dispose() {
    _model.dispose();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _send(String? phone) async {
    final verified = await _model.send(phone ?? '');
    if (!mounted) return;
    if (verified) {
      widget.onVerified?.call();
    } else if (_model.error == null) {
      _code.clear();
    }
  }

  Future<void> _confirm() async {
    if (await _model.confirm(_code.text) && mounted) widget.onVerified?.call();
  }

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: _model, builder: (_, _) => _fields());

  Widget _fields() {
    if (!_model.waitingForCode) {
      return Column(
        key: const ValueKey('number'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _phone,
            enabled: !_model.busy,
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
              errorText: _model.error,
              errorMaxLines: 4,
            ),
            onSubmitted: (_) => _send(_phone.text),
          ),
          const SizedBox(height: Space.lg),
          PrimaryAction(
            _model.busy ? 'Sending code…' : 'Send code',
            onPressed: _model.busy ? null : () => _send(_phone.text),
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
        Semantics(
          liveRegion: true,
          child: Text('Code sent to ${_model.sentTo}'),
        ),
        const SizedBox(height: Space.md),
        TextField(
          controller: _code,
          autofocus: true,
          enabled: !_model.busy,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          decoration: InputDecoration(
            labelText: '6-digit code',
            errorText: _model.error,
            errorMaxLines: 4,
          ),
          onSubmitted: (_) => _confirm(),
        ),
        const SizedBox(height: Space.lg),
        PrimaryAction(
          _model.busy ? 'Checking…' : 'Confirm',
          onPressed: _model.busy ? null : _confirm,
        ),
        const SizedBox(height: Space.sm),
        Wrap(
          children: [
            TextButton(
              onPressed: _model.busy || !_model.canResend
                  ? null
                  : () => _send(_model.sentTo),
              child: Text(
                _model.canResend ? 'Send a new code' : 'New code in 30 seconds',
              ),
            ),
            TextButton(
              onPressed: _model.busy ? null : _model.changeNumber,
              child: const Text('Change number'),
            ),
          ],
        ),
      ],
    );
  }
}
