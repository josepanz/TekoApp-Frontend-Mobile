import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekoapp_mobile/features/notifications/models/push_notification_payload.dart';

// Suite: parseo del push y ruta destino según el tipo de notificación
// Casos: CP-MOB-PAY-042..044 (ver test/qa/casos/CP-PAY.md)
// Tipo: unitaria   Prioridad: P1
// Precondiciones: ninguna (RemoteMessage construido en el test)
// Trazabilidad: tipos de `NotificationType` del backend
void main() {
  group('PushNotificationPayload.fromRemoteMessage', () {
    test('parsea título, cuerpo, tipo y referenceId', () {
      // Arrange
      const message = RemoteMessage(
        notification: RemoteNotification(
          title: 'Servicio aceptado',
          body: 'Ana aceptó tu pedido',
        ),
        data: {'type': 'service_accepted', 'referenceId': 'service-uuid-1'},
      );

      // Act
      final payload = PushNotificationPayload.fromRemoteMessage(message);

      // Assert
      expect(payload.title, 'Servicio aceptado');
      expect(payload.body, 'Ana aceptó tu pedido');
      expect(payload.type, 'service_accepted');
      expect(payload.referenceId, 'service-uuid-1');
    });

    test('trata un referenceId vacío como ausente', () {
      // Arrange
      const message =
          RemoteMessage(data: {'type': 'system', 'referenceId': ''});

      // Act
      final payload = PushNotificationPayload.fromRemoteMessage(message);

      // Assert
      expect(payload.referenceId, isNull);
    });
  });

  group('route', () {
    test('resuelve servicios a /mis-servicios/:id', () {
      for (final type in [
        'service_request',
        'service_accepted',
        'service_rejected',
        'service_completed',
      ]) {
        final payload = PushNotificationPayload(
          title: null,
          body: null,
          type: type,
          referenceId: 'service-uuid-1',
        );
        expect(payload.route, '/mis-servicios/service-uuid-1');
      }
    });

    test('resuelve pagos a /pagos/historial/:id', () {
      const payload = PushNotificationPayload(
        title: null,
        body: null,
        type: 'payment_received',
        referenceId: 'payment-uuid-1',
      );
      expect(payload.route, '/pagos/historial/payment-uuid-1');
    });

    test('no resuelve ruta sin referenceId', () {
      const payload = PushNotificationPayload(
        title: null,
        body: null,
        type: 'service_accepted',
        referenceId: null,
      );
      expect(payload.route, isNull);
    });

    test('resuelve reembolsos y decisiones de solicitud al detalle del pago',
        () {
      for (final type in [
        'payment_refunded',
        'refund_request_approved',
        'refund_request_rejected',
      ]) {
        // Arrange
        final message = RemoteMessage(
          data: {'type': type, 'referenceId': 'payment-uuid-1'},
        );

        // Act
        final route = PushNotificationPayload.fromRemoteMessage(message).route;

        // Assert
        expect(route, '/pagos/historial/payment-uuid-1', reason: type);
      }
    });

    test('un reembolso sin referenceId no navega', () {
      // Arrange
      const message = RemoteMessage(data: {'type': 'payment_refunded'});

      // Act
      final route = PushNotificationPayload.fromRemoteMessage(message).route;

      // Assert
      expect(route, isNull);
    });

    test('payment_collected no abre el detalle del pago del cliente', () {
      // Arrange
      const message = RemoteMessage(
        data: {'type': 'payment_collected', 'referenceId': 'payment-uuid-1'},
      );

      // Act
      final route = PushNotificationPayload.fromRemoteMessage(message).route;

      // Assert
      expect(route, isNull);
    });

    test('no resuelve ruta para tipos sin pantalla propia', () {
      const payload = PushNotificationPayload(
        title: null,
        body: null,
        type: 'rating_received',
        referenceId: 'rating-uuid-1',
      );
      expect(payload.route, isNull);
    });
  });
}
