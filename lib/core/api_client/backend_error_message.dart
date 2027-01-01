import 'package:dio/dio.dart';

/// Mensaje legible del envelope de error del backend
/// (`{success:false, error:{code,message,errors?,...}}`).
///
/// Un 400 de validación (class-validator) llega con `message` genérico ("Múltiples errores de
/// validación") y el detalle por campo en `error.errors`; en ese caso se devuelve el detalle
/// (unido con "; ") para que el usuario vea qué campo falló. Sin `errors`, devuelve `message`.
/// Devuelve `null` si la respuesta no tiene la forma esperada.
String? extractBackendMessage(DioException error) {
  final data = error.response?.data;
  if (data is! Map<String, dynamic>) return null;
  final errorField = data['error'];
  if (errorField is! Map<String, dynamic>) return null;

  final errors = errorField['errors'];
  if (errors is List) {
    final fieldMessages = errors
        .whereType<String>()
        .map((message) => message.trim())
        .where((message) => message.isNotEmpty)
        .toList();
    if (fieldMessages.isNotEmpty) return fieldMessages.join('; ');
  }
  final message = errorField['message'];
  return message is String ? message : null;
}
