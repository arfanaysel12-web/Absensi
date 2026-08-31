import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  AppUser? _user;

  AppUser? get user => _user;

  bool get isLoggedIn => _user != null;

  bool get isStudent => _user?.role == UserRole.siswa;

  /// Login via REST API. Return false bila kredensial salah / server mati.
  Future<bool> loginViaApi(String email, String password) async {
    try {
      final user = await ApiService.login(email, password);
      _user = user;
      notifyListeners();
      return true;
    } on ApiException {
      return false;
    } catch (_) {
      return false;
    }
  }

  void loginAsAdmin() {
    _user = const AppUser(
      id: 'u01',
      name: 'Budi Santoso, S.Kom',
      email: 'admin@attendify.sch.id',
      role: UserRole.admin,
      avatarColorSeed: 'admin',
    );
    notifyListeners();
  }

  void loginAsTeacher() {
    _user = const AppUser(
      id: 'u02',
      name: 'Siti Rahayu, M.Pd',
      email: 'guru@attendify.sch.id',
      role: UserRole.guru,
      avatarColorSeed: 'guru',
    );
    notifyListeners();
  }

  void loginAsStudent() {
    _user = const AppUser(
      id: 'u03',
      name: 'Arfan Aysel',
      email: 'arfan@siswa.sch.id',
      role: UserRole.siswa,
      studentId: 's01',
      avatarColorSeed: 'siswa',
    );
    notifyListeners();
  }

  void logout() {
    _user = null;
    notifyListeners();
  }
}
