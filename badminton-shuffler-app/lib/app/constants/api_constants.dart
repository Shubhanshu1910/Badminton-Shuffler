class ApiConstants {
  ApiConstants._();

  /// Base REST URL. Overridable at build time so the same code runs locally
  /// and in production (Railway) without edits, e.g.
  /// `--dart-define=API_BASE_URL=https://your-api.up.railway.app/api`.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:3000/api',
  );

  /// Socket.IO URL (same host as the API, without the `/api` prefix), e.g.
  /// `--dart-define=SOCKET_URL=https://your-api.up.railway.app`.
  static const String socketUrl = String.fromEnvironment(
    'SOCKET_URL',
    defaultValue: 'http://127.0.0.1:3000',
  );
}
