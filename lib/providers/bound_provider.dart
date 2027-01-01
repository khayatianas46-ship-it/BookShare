import 'dart:async';

import 'package:flutter/foundation.dart';

import '../utils/library_exception.dart';

/// Base des providers qui dépendent de la personne connectée : les écoutes
/// Firestore sont relancées quand le compte ou les droits changent.
abstract class BoundProvider extends ChangeNotifier {
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  String? _key;
  bool _disposed = false;
  String? error;

  /// Vide les données de l'utilisateur précédent.
  @protected
  void reset();

  @protected
  void rebind(String key, void Function() start) {
    if (_key == key) return;
    _key = key;
    _cancelAll();
    error = null;
    reset();
    start();
    // On est peut-être en train de construire l'écran : on notifie juste après.
    Future.microtask(refresh);
  }

  @protected
  void listen<T>(Stream<T> stream, void Function(T data) onData) {
    _subscriptions.add(
      stream.listen(
        (data) {
          onData(data);
          refresh();
        },
        onError: (Object e) {
          error = errorMessage(e);
          debugPrint('$runtimeType : $e');
          refresh();
        },
      ),
    );
  }

  @protected
  void refresh() {
    if (!_disposed) notifyListeners();
  }

  void _cancelAll() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelAll();
    super.dispose();
  }
}
