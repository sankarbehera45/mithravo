import 'package:material_ui/material_ui.dart';

import '../../../core/theme/brand.dart';
import '../../../core/widgets/controls.dart';
import '../domain/account.dart';
import 'phone_form.dart';

class AccountPage extends StatefulWidget {
  const AccountPage(this.account, {super.key, required this.local});
  final AccountGateway account;
  final bool local;

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  late final _changes = widget.account.changes;
  bool _busy = false;
  String? _error;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on AccountIssue catch (issue) {
      if (mounted && issue != AccountIssue.cancelled) {
        setState(() => _error = accountMessage(issue));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _google() => _run(widget.account.continueWithGoogle);

  Future<void> _addPhone() => editor<void>(
    context,
    'Verify your phone',
    Builder(
      builder: (sheet) =>
          PhoneForm(widget.account, onVerified: () => Navigator.pop(sheet)),
    ),
  );

  List<Widget> _signedOut(TextTheme type) => [
    Semantics(
      header: true,
      child: Text('Sign in or create an account', style: type.titleLarge),
    ),
    const SizedBox(height: Space.sm),
    const Text(
      'You can browse without one. A verified phone number is needed '
      'before you request a session.',
    ),
    const SizedBox(height: Space.xl),
    PhoneForm(widget.account),
    const Padding(
      padding: EdgeInsets.symmetric(vertical: Space.xl),
      child: Divider(),
    ),
    OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 56),
        foregroundColor: Brand.ink,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(Space.radius)),
        ),
      ),
      onPressed: _busy ? null : _google,
      child: Text(
        _busy ? 'Opening Google…' : 'Continue with Google',
        textAlign: TextAlign.center,
      ),
    ),
  ];

  List<Widget> _signedIn(TextTheme type, Member member) => [
    Semantics(
      header: true,
      child: Text(member.name ?? 'You’re signed in', style: type.titleLarge),
    ),
    const SizedBox(height: Space.lg),
    if (member.phone case final phone?)
      _Linked(Icons.phone_outlined, 'Verified phone', phone)
    else
      FormRow(
        icon: Icons.phone_outlined,
        label: 'Needed to request a session',
        value: 'Verify your phone',
        onTap: _addPhone,
      ),
    const Divider(),
    if (member.googleEmail case final email?)
      _Linked(Icons.mail_outline, 'Google account', email)
    else
      FormRow(
        icon: Icons.mail_outline,
        label: 'Another way to sign in',
        value: _busy ? 'Please wait…' : 'Add Google',
        onTap: _google,
      ),
    const Divider(),
    const SizedBox(height: Space.lg),
    Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed: _busy ? null : () => _run(widget.account.signOut),
        child: const Text('Sign out'),
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Space.column),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Space.edge),
              child: StreamBuilder<Member?>(
                stream: _changes,
                initialData: widget.account.current,
                builder: (context, snapshot) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.local) ...[
                      const Text(
                        'Local test accounts · No SMS is sent. '
                        'Find the code in the “Start local services” terminal.',
                        style: TextStyle(
                          color: Brand.warning,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: Space.sm),
                    ],
                    if (snapshot.data case final member?)
                      ..._signedIn(type, member)
                    else
                      ..._signedOut(type),
                    if (_error case final error?) ...[
                      const SizedBox(height: Space.md),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          error,
                          style: const TextStyle(color: Brand.error),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Linked extends StatelessWidget {
  const _Linked(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.md),
        child: Row(
          children: [
            Icon(icon, color: Brand.teal),
            const SizedBox(width: Space.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: type.bodyMedium),
                  Text(value, style: type.titleMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
