// Suite: resolvePayableBaseAmount — misma base que el servidor para pagar y aplicar cupón (W4).
// Casos: CP-MOB-PAY-022 (ver test/qa/casos/CP-PAY.md)
// Tipo: unitaria   Prioridad: P0
// Trazabilidad: DEF-BE-058 (orden finalAmount -> oferta aceptada -> fixedPrice -> totalAmount).

import 'package:flutter_test/flutter_test.dart';
import 'package:tekoapp_mobile/features/payments/models/payable_base_amount.dart';
import 'package:tekoapp_mobile/features/services/models/request_status.dart';
import 'package:tekoapp_mobile/features/services/models/service.dart';
import 'package:tekoapp_mobile/features/services/models/service_request.dart';

Service _service({
  double? finalAmount,
  double? fixedPrice,
  double? totalAmount,
}) =>
    Service.fromJson({
      'id': 1,
      'referenceId': 'svc-uuid-1',
      'userId': 1,
      'categoryId': 3,
      'serviceTypeId': 4,
      'title': 'Reparación',
      'description': 'desc',
      'status': 'COMPLETED',
      'latitude': -25.2,
      'longitude': -57.5,
      'address': 'Av. España 1234',
      'isLocationApproximate': false,
      'images': <String>[],
      'isUrgent': false,
      'createdAt': '2026-08-08T10:00:00.000Z',
      'finalAmount': finalAmount,
      'fixedPrice': fixedPrice,
      'totalAmount': totalAmount,
      'users': {
        'id': 10,
        'referenceId': 'client-uuid-1',
        'firstName': 'María',
        'lastName': 'López',
        'email': 'maria@example.com',
      },
    });

ServiceRequest _request(
  RequestStatus status, {
  double? price,
  String createdAt = '2026-08-08T10:00:00.000Z',
}) =>
    ServiceRequest(
      id: 1,
      referenceId: 'req-$createdAt',
      serviceId: 'svc-uuid-1',
      professionalId: 2,
      status: status,
      proposedPrice: price,
      createdAt: DateTime.parse(createdAt),
    );

void main() {
  test('finalAmount manda sobre todo lo demás', () {
    final base = resolvePayableBaseAmount(
      _service(finalAmount: 90000, fixedPrice: 70000, totalAmount: 60000),
      [_request(RequestStatus.accepted, price: 80000)],
    );
    expect(base, 90000);
  });

  test('sin finalAmount usa el precio de la oferta aceptada', () {
    final base = resolvePayableBaseAmount(
      _service(fixedPrice: 70000, totalAmount: 60000),
      [
        _request(RequestStatus.rejected, price: 50000),
        _request(RequestStatus.accepted, price: 80000),
      ],
    );
    expect(base, 80000);
  });

  test('con varias ofertas aceptadas toma la más reciente', () {
    final base = resolvePayableBaseAmount(_service(), [
      _request(
        RequestStatus.accepted,
        price: 1000,
        createdAt: '2026-08-01T10:00:00.000Z',
      ),
      _request(
        RequestStatus.accepted,
        price: 2000,
        createdAt: '2026-08-09T10:00:00.000Z',
      ),
    ]);
    expect(base, 2000);
  });

  test('oferta aceptada sin precio cae a fixedPrice', () {
    final base = resolvePayableBaseAmount(
      _service(fixedPrice: 70000, totalAmount: 60000),
      [_request(RequestStatus.accepted)],
    );
    expect(base, 70000);
  });

  test('ofertas pendientes no cuentan: cae a fixedPrice y luego a totalAmount',
      () {
    final pending = [_request(RequestStatus.pending, price: 5000)];
    expect(
      resolvePayableBaseAmount(
        _service(fixedPrice: 70000, totalAmount: 60000),
        pending,
      ),
      70000,
    );
    expect(
      resolvePayableBaseAmount(_service(totalAmount: 60000), pending),
      60000,
    );
  });

  test('sin ninguna fuente devuelve null', () {
    expect(resolvePayableBaseAmount(_service(), const []), isNull);
  });
}
