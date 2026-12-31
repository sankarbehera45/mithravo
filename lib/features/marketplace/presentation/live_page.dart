import 'package:material_ui/material_ui.dart';

import '../../../core/theme/brand.dart';
import '../domain/market.dart';

import 'dart:async';

import '../../../core/view_model.dart';
import 'services.dart';

class LiveModel extends ViewModel {
  LiveModel(this.api, this.action, this.fields);
  final Market api;
  final String action;
  final RecordData fields;
  RecordData? data;
  bool busy = false;
  String? error;

  Future<void> load([String? command, RecordData input = const {}]) async {
    if (busy) return;
    update(() {
      busy = true;
      error = null;
    });
    try {
      if (command != null) await api.call(command, input);
      final result = await api.call(action, fields);
      update(() => data = result);
    } on MarketError catch (e) {
      update(() => error = e.message);
    } finally {
      update(() => busy = false);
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
  });
  final String title, action;
  final RecordData fields;
  final bool operator;
  final List<Widget> Function(BuildContext, LiveModel, RecordData) content;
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
          model.load();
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
            child: RefreshIndicator(
              onRefresh: () => model.load(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(Space.edge),
                children: [
                  if (model.busy) const LinearProgressIndicator(),
                  if (model.error case final message?) ...[
                    Text(message, style: const TextStyle(color: Brand.warning)),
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
        ),
      ),
    ),
  );
}
