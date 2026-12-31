import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/brand.dart';
import '../../../../core/widgets/controls.dart';
import '../../../../core/widgets/feedback.dart';
import '../../domain/application.dart';
import '../view_models/application_view_model.dart';
import 'application_steps.dart';

String _message(ApplicationIssue issue) => switch (issue) {
  ApplicationIssue.signedOut => 'Please sign in again to continue.',
  ApplicationIssue.requirements =>
    'Verify your phone and add Google from your account first.',
  ApplicationIssue.input =>
    'Some answers need another look before we can save.',
  ApplicationIssue.conflict =>
    'This application changed on another device. Go back and open it again.',
  ApplicationIssue.connection =>
    'Check your connection. Your answers are still here.',
  ApplicationIssue.configuration =>
    'Photographer sign-up isn’t open in this build.',
  ApplicationIssue.unavailable => 'We couldn’t save that. Please try again.',
};

class ApplicationPage extends StatefulWidget {
  const ApplicationPage(this.gateway, {super.key});
  final ApplicationGateway gateway;

  @override
  State<ApplicationPage> createState() => _ApplicationPageState();
}

class _ApplicationPageState extends State<ApplicationPage> {
  late final _model = ApplicationViewModel(widget.gateway);
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _model.load();
  }

  @override
  void dispose() {
    _model.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toTop() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _next() async {
    final before = _model.step;
    await _model.next();
    if (mounted && _model.step != before) _toTop();
  }

  Future<void> _saveAndClose() async {
    if (await _model.save() && mounted) Navigator.pop(context);
  }

  Future<void> _leave() async {
    if (_model.step != ApplicationStep.profile) {
      _model.back();
      _toTop();
      return;
    }
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave without saving?'),
        content: const Text('Your latest changes will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.pop(context);
  }

  bool get _editing =>
      _model.loaded &&
      (_model.state == ApplicationState.none ||
          _model.state == ApplicationState.draft);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _model,
    builder: (context, _) => PopScope(
      canPop:
          !_editing ||
          (_model.step == ApplicationStep.profile && !_model.dirty),
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !_model.busy) _leave();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Offer your services')),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Space.column),
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.all(Space.edge),
                child: _body(),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _body() {
    if (!_model.loaded) {
      final issue = _model.issue;
      if (issue == null) {
        return const LoadingRows(label: 'Opening your application');
      }
      final retry =
          issue == ApplicationIssue.connection ||
          issue == ApplicationIssue.unavailable;
      return Notice(
        error: true,
        title: 'We couldn’t open your application',
        detail: retry
            ? 'Check your connection and try again.'
            : _message(issue),
        action: retry ? 'Try again' : 'Back to account',
        onTap: retry ? _model.load : () => Navigator.pop(context),
      );
    }
    final type = Theme.of(context).textTheme;
    final error = switch (_model.issue) {
      final issue? => Padding(
        padding: const EdgeInsets.only(bottom: Space.md),
        child: Semantics(
          liveRegion: true,
          child: Text(
            _message(issue),
            style: const TextStyle(color: Brand.error),
          ),
        ),
      ),
      null => const SizedBox.shrink(),
    };
    if (!_editing) {
      final approved = _model.state == ApplicationState.approved;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(
              approved ? 'You’re approved' : 'Sent for review',
              style: type.titleLarge,
            ),
          ),
          const SizedBox(height: Space.sm),
          Text(
            approved
                ? 'Your profile has passed review.'
                : 'Customers can’t see your profile yet. We need to check your '
                      'identity and sample work before it can go live.',
          ),
          const SizedBox(height: Space.xl),
          ApplicationSummary(_model),
          if (!approved) ...[
            error,
            TextButton(
              onPressed: _model.busy ? null : _model.withdraw,
              child: const Text('Take back and make changes'),
            ),
          ],
        ],
      );
    }
    final last = _model.step == ApplicationStep.review;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Step ${_model.step.index + 1} of ${ApplicationStep.values.length}',
        ),
        Semantics(
          header: true,
          child: Text(_model.step.title, style: type.titleLarge),
        ),
        const SizedBox(height: Space.lg),
        switch (_model.step) {
          ApplicationStep.profile => ProfileStep(_model),
          ApplicationStep.package => PackageStep(_model),
          ApplicationStep.review => ReviewStep(_model),
        },
        const SizedBox(height: Space.lg),
        error,
        PrimaryAction(
          _model.busy
              ? 'Please wait…'
              : last
              ? 'Send for review'
              : 'Save and continue',
          onPressed: last
              ? (_model.canSubmit ? _model.submit : null)
              : (_model.busy ? null : _next),
        ),
        TextButton(
          onPressed: _model.busy ? null : _saveAndClose,
          child: const Text('Save and finish later'),
        ),
      ],
    );
  }
}
