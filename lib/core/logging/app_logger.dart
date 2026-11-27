import 'dart:collection';
import 'package:flutter/foundation.dart';

/// Standart formatlı ve bellek sınırlı uygulama log yöneticisi.
class AppLogger {
  AppLogger._();

  static const int _maxEntries = 200;
  static final ListQueue<String> _recentLogs = ListQueue<String>(_maxEntries);

  static List<String> get recentLogs => List.unmodifiable(_recentLogs);

  static void success(String module, String fn, String message) {
    _record('INFO', '[$module][$fn] ✅ başarılı — $message');
  }

  static void warn(String module, String fn, String message) {
    _record('WARN', '[$module][$fn] ⚠️ uyarı — $message');
  }

  static void error(
    String module,
    String fn,
    String reason, [
    Object? err,
    StackTrace? stack,
  ]) {
    final detail = err != null ? ' ($err)' : '';
    _record('ERROR', '[$module][$fn] ❌ hata — $reason$detail');
    if (stack != null && kDebugMode) {
      debugPrintStack(stackTrace: stack);
    }
  }

  static void _record(String level, String line) {
    final formatted = '${DateTime.now().toIso8601String()} | $level | $line';
    if (_recentLogs.length >= _maxEntries) {
      _recentLogs.removeFirst();
    }
    _recentLogs.addLast(formatted);
    if (kDebugMode) {
      debugPrint(formatted);
    }
  }

  static void clear() => _recentLogs.clear();
}
