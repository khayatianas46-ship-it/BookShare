import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/member.dart';
import '../services/auth_service.dart';
import '../services/push_service.dart';

/// Session courante. Nommé AppAuthProvider car Firebase a déjà un
/// AuthProvider.
class AppAuthProvider extends ChangeNotifier {
  final AuthService service;
  final PushService _push;
  StreamSubscription<dynamic>? _authSubscription;
  StreamSubscription<Member?>? _memberSubscription;
  String? _preparedUid;

  bool loading = true;
  bool signedIn = false;
  Member? member;

  AppAuthProvider(this.service, this._push) {
    _authSubscription = service.authChanges().listen((user) {
      _memberSubscription?.cancel();
      member = null;
      signedIn = user != null;
      loading = signedIn;
      if (user != null) {
        _memberSubscription = service.watchMember(user.uid).listen(
          _onMember,
          onError: (Object e) {
            debugPrint('Profil : $e');
            loading = false;
            notifyListeners();
          },
        );
      } else {
        _preparedUid = null;
      }
      notifyListeners();
    });
  }

  void _onMember(Member? value) {
    member = value;
    loading = false;
    notifyListeners();
    if (value != null && _preparedUid != value.id) {
      _preparedUid = value.id;
      service.syncDirectory(value).catchError(
            (Object e) => debugPrint('Annuaire : $e'),
          );
      _push.register(value.id);
    }
  }

  bool get isStaff => member?.isStaff ?? false;
  bool get isAdmin => member?.isAdmin ?? false;
  bool get isActive => member?.isActive ?? false;

  @override
  void dispose() {
    _authSubscription?.cancel();
    _memberSubscription?.cancel();
    super.dispose();
  }
}
