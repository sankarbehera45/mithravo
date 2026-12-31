import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/brand.dart';
import '../../../../core/widgets/controls.dart';
import '../../../../core/widgets/motion.dart';
import '../../../marketplace/domain/market.dart';
import '../../../marketplace/presentation/services.dart';
import '../../../provider/domain/application.dart';
import '../../../provider/presentation/views/application_page.dart';
import '../../domain/account.dart';
import '../view_models/account_view_model.dart';
import 'phone_form.dart';

class AccountPage extends StatefulWidget {
  const AccountPage(
    this.account, {
    super.key,
    this.applications,
    required this.local,
  });
  final AccountGateway account;
  final ApplicationGateway? applications;
  final bool local;

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  late final _model = AccountViewModel(widget.account);

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  Future<void> _addPhone() => editor<void>(
    context,
    'Verify your phone',
    Builder(
      builder: (sheet) =>
          PhoneForm(widget.account, onVerified: () => Navigator.pop(sheet)),
    ),
  );

  Future<void> _delete(Market market) async {
    final sure = await prompt(
      context,
      'Delete my account',
      hint:
          'This removes your profile, photos, favourites and sign-in for good. '
          'Finished bookings stay with the other person, without your messages.',
    );
    if (sure == null || !mounted) return;
    try {
      await market.call('deleteAccount');
      await _model.signOut();
      if (mounted) notice(context, 'Your account was deleted.');
    } on MarketError catch (e) {
      if (mounted) notice(context, e.message);
    }
  }

  void _offerServices(ApplicationGateway applications) => Navigator.of(context)
      .push<void>(
        MaterialPageRoute(builder: (_) => ApplicationPage(applications)),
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
      child: Row(
        children: [
          Expanded(child: Divider()),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: Space.lg),
            child: Text('or'),
          ),
          Expanded(child: Divider()),
        ],
      ),
    ),
    OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 56),
        foregroundColor: Brand.ink,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(Space.radius)),
        ),
      ),
      onPressed: _model.busy ? null : _model.continueWithGoogle,
      child: Text(
        _model.busy ? 'Opening Google…' : 'Continue with Google',
        textAlign: TextAlign.center,
      ),
    ),
  ];

  List<Widget> _signedIn(TextTheme type, Member member) => [
    Row(
      children: [
        Avatar(member.name ?? '', size: 56),
        const SizedBox(width: Space.lg),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              member.name ?? 'You’re signed in',
              style: type.titleLarge,
            ),
          ),
        ),
      ],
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
        value: _model.busy ? 'Please wait…' : 'Add Google',
        onTap: _model.continueWithGoogle,
      ),
    const Divider(),
    if (widget.applications case final applications?) ...[
      FormRow(
        icon: Icons.photo_camera_outlined,
        label: 'For photographers',
        value: 'Offer your services',
        onTap: () => _offerServices(applications),
      ),
      const Divider(),
    ],
    const SizedBox(height: Space.lg),
    Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed: _model.busy ? null : _model.signOut,
        child: const Text('Sign out'),
      ),
    ),
    if (Services.maybe(context) case final services?)
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          style: TextButton.styleFrom(foregroundColor: Brand.error),
          onPressed: _model.busy ? null : () => _delete(services.market),
          child: const Text('Delete my account'),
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
              child: ListenableBuilder(
                listenable: _model,
                builder: (context, _) => Column(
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
                      const SizedBox(height: Space.lg),
                    ],
                    Smooth(
                      child: Column(
                        key: ValueKey(_model.member != null),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: switch (_model.member) {
                          final member? => _signedIn(type, member),
                          null => _signedOut(type),
                        },
                      ),
                    ),
                    if (_model.error case final error?) ...[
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
