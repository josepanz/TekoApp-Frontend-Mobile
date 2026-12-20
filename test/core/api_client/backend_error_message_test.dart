// Suite: extractBackendMessage — mensaje del envelope de error, con detalle por campo (W4).
// Casos: CP-MOB-ERR-001 (ver test/qa/casos/CP-ERR.md)
// Tipo: unitaria   Prioridad: P1
// Trazabilidad: DEF-MOB-002.

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekoapp_mobile/core/api_client/backend_error_message.dart';

DioException _error(Object? data, {int status = 400}) => DioException(
      requestOptions: RequestOptions(path: '/x'),
      response: Response(
        requestOptions: RequestOptions(path: '/x'),
        statusCode: status,
        data: data,
      ),
    );

void main() {
  test('con errores por campo devuelve el detalle y no el mensaje genérico',
      () {
    final message = extractBackendMessage(
      _error({
        'success': false,
        'error': {
          'code': 400,
          'message': 'Múltiples errores de validación',
          'errors': [
            'rating must not be greater than 5',
            'comment must be a string',
          ],
        },
      }),
    );
    expect(
      message,
      'rating must not be greater than 5; comment must be a string',
    );
  });

  test('sin errors devuelve message', () {
    final message = extractBackendMessage(
      _error({
        'success': false,
        'error': {
          'code': 409,
          'message': 'Ya calificaste este servicio',
          'errors': [],
        },
      }),
    );
    expect(message, 'Ya calificaste este servicio');
  });

  test('respuesta sin la forma esperada devuelve null', () {
    expect(extractBackendMessage(_error('<html>')), isNull);
    expect(extractBackendMessage(_error({'error': 'boom'})), isNull);
    expect(
      extractBackendMessage(
        DioException(requestOptions: RequestOptions(path: '/x')),
      ),
      isNull,
    );
  });
}
