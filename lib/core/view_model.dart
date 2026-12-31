import 'package:flutter/foundation.dart';

/// Holds what a screen shows and what it can do, without any widgets.
/// Views listen to it and rebuild whenever [update] is called.
abstract class ViewModel extends ChangeNotifier {
  bool _disposed = false;

  /// Applies a change and tells the view. Ignored once the screen has closed,
  /// so a slow reply cannot update a screen that is gone.
  @protected
  void update(VoidCallback change) {
    if (_disposed) return;
    change();
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
