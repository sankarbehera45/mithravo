import 'package:material_ui/material_ui.dart';

import '../../../core/theme/brand.dart';
import '../domain/market.dart';

import 'dart:async';

import '../../../core/view_model.dart';
import '../../../core/widgets/feedback.dart';
import 'services.dart';

class LiveModel extends ViewModel {
  LiveModel(this.api, this.action, this.fields);
  final Market api;
  final String action;
  final RecordData fields;
  RecordData? data;
  bool busy = false;
  String? error;
  var _request = 0;

  /// Loads the page. A [command] runs first and blocks a second tap meanwhile.
  /// Returns whether everything worked.
  Future<bool> load([String? command, RecordData input = const {}]) async {
    if (busy) return false;
    final request = ++_request;
    update(() {
      busy = true;
      error = null;
    });
    try {
      if (command != null) await api.call(command, input);
      final result = await api.call(action, fields);
      if (request == _request) update(() => data = result);
      return true;
    } on MarketError catch (e) {
      update(() => error = e.message);
      return false;
    } finally {
      update(() => busy = false);
    }
  }

  /// Checks for news without interrupting. A tap made meanwhile wins.
  Future<void> refresh() async {
    if (busy) return;
    final request = ++_request;
    try {
      final result = await api.call(action, fields);
      if (request == _request) update(() => data = result);
    } on MarketError {
      // The next check, or the person's own action, reports a real problem.
    }
  }
}

class LivePage extends StatefulWidget {
  const LivePage(
    this.title,
    this.content, {
    super.key,
    this.action = 'dashboard',
    this.fields = const {},
    this.operator = false,
    this.footer,
  });
  final String title, action;
  final RecordData fields;
  final bool operator;
  final List<Widget> Function(BuildContext, LiveModel, RecordData) content;

  /// Stays in view below the scrolling content.
  final Widget? Function(BuildContext, LiveModel, RecordData)? footer;
  @override
  State<LivePage> createState() => _LivePageState();
}

class _LivePageState extends State<LivePage> {
  late final LiveModel model;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    final api = Services.of(context);
    model = LiveModel(
      widget.operator ? api.operations! : api.market,
      widget.action,
      widget.fields,
    )..load();
    if (!widget.operator) {
      timer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (ModalRoute.of(context)?.isCurrent == true &&
            WidgetsBinding.instance.lifecycleState ==
                AppLifecycleState.resumed &&
            model.error == null) {
          model.refresh();
        }
      });
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: model.busy ? null : () => model.load(),
          ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Space.column),
            child: Column(
              children: [
                SizedBox(
                  height: 3,
                  child: model.busy && model.data != null
                      ? const LinearProgressIndicator()
                      : null,
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () => model.load(),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(Space.edge),
                      children: [
                        if (model.busy && model.data == null)
                          LoadingRows(
                            label: 'Loading ${widget.title.toLowerCase()}',
                          ),
                        if (model.error case final message?) ...[
                          Text(
                            message,
                            style: const TextStyle(color: Brand.warning),
                          ),
                          TextButton(
                            onPressed: () => model.load(),
                            child: const Text('Refresh status'),
                          ),
                        ],
                        if (model.data case final data?)
                          AbsorbPointer(
                            absorbing: model.busy,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: widget.content(context, model, data),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (model.data case final data?)
                  ?widget.footer?.call(context, model, data),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
