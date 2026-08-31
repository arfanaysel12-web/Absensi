import 'package:flutter/foundation.dart';

class AppConfig {
  AppConfig._();

  static const int _port = 8090;
  static const String _apiPath = 'api';

  /// Base URL REST API PHP.
  ///
  /// - Flutter Web  → http://localhost:8090/api
  /// - Android emulator → http://10.0.2.2:8090/api
  /// - Android device fisik → sesuaikan IP di sini.
  ///
  /// Untuk menjalankan server:
  ///   C:\xampp\php\php.exe -S 0.0.0.0:8090 -t backend
  static String get baseUrl => 'http://$_host:$_port/$_apiPath';

  static String get _host => kIsWeb ? 'localhost' : '10.0.2.2';
}
