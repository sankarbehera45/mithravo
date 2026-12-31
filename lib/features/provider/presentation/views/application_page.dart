import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/brand.dart';
import '../../../../core/widgets/controls.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/motion.dart';
import '../../domain/application.dart';
import '../view_models/application_view_model.dart';
import 'application_steps.dart';
import '../../../marketplace/presentation/portfolio.dart';
import '../../../marketplace/presentation/services.dart';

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
  bool _reminded = false;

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

  /// Sends when ready. Otherwise shows the person what is still needed.
  Future<void> _send() async {
    if (_model.canSubmit) {
      await _model.submit();
      if (mounted && _model.state == ApplicationState.submitted) _toTop();
      return;
    }
    setState(() => _reminded = true);
    final end = _scroll.position.maxScrollExtent;
    final duration = motion(context, const Duration(milliseconds: 350));
    if (duration == Duration.zero) {
      _scroll.jumpTo(end);
    } else {
      await _scroll.animateTo(
        end,
        duration: duration,
        curve: Curves.easeOutCubic,
      );
    }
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
        appBar: AppBar(
          title: Text(_editing ? _model.step.title : 'Offer your services'),
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Space.column),
              child: Column(
                children: [
                  if (_editing)
                    _Progress(
                      _model.step,
                      onExit: _model.busy ? null : _saveAndClose,
                    ),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _scroll,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.all(Space.edge),
                      child: Smooth(
                        child: KeyedSubtree(
                          key: ValueKey((
                            _model.loaded,
                            _model.state == ApplicationState.submitted,
                            _model.step,
                          )),
                          child: _body(),
                        ),
                      ),
                    ),
                  ),
                  if (_editing) _actions(),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// Stays above the keyboard, so the way forward is always in view.
  Widget _actions() {
    final last = _model.step == ApplicationStep.review;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Brand.paper,
        border: Border(top: BorderSide(color: Brand.rule)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.edge,
          vertical: Space.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _error(),
            if (last && _reminded && !_model.canSubmit && !_model.busy)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.md),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    _model.phoneVerified && _model.emailVerified
                        ? 'Tick all three statements to send.'
                        : 'Finish verifying your account to send.',
                    style: const TextStyle(color: Brand.error),
                  ),
                ),
              ),
            PrimaryAction(
              _model.busy
                  ? 'Please wait…'
                  : last
                  ? 'Send for review'
                  : 'Continue',
              onPressed: last
                  ? (_model.busy ? null : _send)
                  : (_model.busy ? null : _next),
            ),
          ],
        ),
      ),
    );
  }

  Widget _error() => switch (_model.issue) {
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
    if (_editing) {
      final step = switch (_model.step) {
        ApplicationStep.profile => ProfileStep(_model),
        ApplicationStep.package => PackageStep(_model),
        ApplicationStep.review => ReviewStep(_model),
      };
      final feedback = _model.feedback;
      if (feedback == null) return step;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Fact(Icons.feedback_outlined, 'Please change this', feedback),
          step,
        ],
      );
    }
    final approved = _model.state == ApplicationState.approved;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReviewStatus(approved: approved),
        if (Services.maybe(context) != null)
          FormRow(
            icon: Icons.photo_library_outlined,
            label: 'Your work',
            value: 'Manage portfolio',
            onTap: () => openPage(context, const AlbumPage()),
          ),
        const SizedBox(height: Space.xl),
        ApplicationSummary(_model),
        _error(),
        if (approved)
          const Text(
            'Changes are checked before customers see them. Your current '
            'listing stays live meanwhile.',
          ),
        TextButton(
          onPressed: _model.busy
              ? null
              : approved
              ? _model.revise
              : _model.withdraw,
          child: Text(
            approved
                ? 'Change profile or package'
                : 'Take back and make changes',
          ),
        ),
      ],
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress(this.step, {required this.onExit});
  final ApplicationStep step;
  final VoidCallback? onExit;

  @override
  Widget build(BuildContext context) {
    final total = ApplicationStep.values.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.edge,
        Space.xs,
        Space.edge,
        Space.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text('Step ${step.index + 1} of $total'),
                ),
                TextButton(
                  onPressed: onExit,
                  child: const Text('Save and exit'),
                ),
              ],
            ),
          ),
          ExcludeSemantics(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: (step.index + 1) / total),
              duration: motion(context, const Duration(milliseconds: 350)),
              curve: Curves.easeOutCubic,
              builder: (_, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 6,
                color: Brand.teal,
                backgroundColor: Brand.rule,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
