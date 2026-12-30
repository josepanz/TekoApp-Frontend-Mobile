/// Sesión activa de la cuenta (`GET /auth/sessions`): un dispositivo o navegador con la sesión
/// iniciada. [id] es el identificador de la sesión que se usa para cerrarla.
class AuthSession {
  const AuthSession({
    required this.id,
    required this.createdAt,
    required this.lastUsedAt,
    required this.expiresAt,
    required this.current,
    this.userAgent,
    this.ip,
  });

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      id: json['id'] as String,
      userAgent: json['userAgent'] as String?,
      ip: json['ip'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      lastUsedAt: DateTime.parse(json['lastUsedAt'] as String),
      expiresAt: DateTime.parse(json['expiresAt'] as String),
      current: json['current'] as bool,
    );
  }

  final String id;
  final String? userAgent;
  final String? ip;
  final DateTime createdAt;
  final DateTime lastUsedAt;
  final DateTime expiresAt;

  /// `true` si es la sesión de este dispositivo.
  final bool current;
}
