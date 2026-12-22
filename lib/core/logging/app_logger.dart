import 'dart:developer' as developer;

/// Central logger. Private user data / token kabhi log nahi hota.
abstract final class AppLogger {
  static void info(String message) =>
      developer.log(message, name: 'KadakStore');

  static void error(String message, [Object? error, StackTrace? stack]) =>
      developer.log(
        message,
        name: 'KadakStore',
        error: error,
        stackTrace: stack,
      );
}
