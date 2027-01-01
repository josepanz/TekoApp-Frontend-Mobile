import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../promotions/providers/promotions_repository_provider.dart';
import '../models/payment_method.dart';
import 'payments_repository_provider.dart';

/// El backend aceptó la petición pero rechazó el código de promoción en sí (cupo agotado, límite
/// por usuario alcanzado, etc.) — `POST /promotions/apply` responde 200 con `success:false`, no
/// un error HTTP (ver `openspec/decisions.md`), así que esto NO es un `PromotionFailure`.
class PromotionRejected implements Exception {
  const PromotionRejected(this.message);

  final String? message;
}

/// Pagar un servicio completado — si hay código de promoción, lo aplica primero (efecto real,
/// solo acá, nunca como preview) y manda `promotionCode` a `POST /payments`. El monto NO se manda:
/// lo calcula el servidor (DEF-BE-058). Ver `openspec/changes/0004-payments-and-ratings.md`.
class PayServiceController extends AsyncNotifier<void> {
  /// `serviceId|code` ya aplicados con éxito: en un reintento (pago fallido, 409 transitorio) no se
  /// vuelve a llamar a `POST /promotions/apply` — el uso ya quedó registrado y reaplicar podría
  /// rechazarse por límite de uso por usuario.
  final _appliedPromotions = <String>{};

  @override
  FutureOr<void> build() {}

  Future<void> submit({
    required String professionalReferenceId,
    required String serviceId,
    required double serviceAmount,
    required PaymentMethod method,
    String? promotionCode,
    String? captchaToken,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final hasPromo = promotionCode != null && promotionCode.isNotEmpty;
      final appliedKey = '$serviceId|$promotionCode';
      if (hasPromo && !_appliedPromotions.contains(appliedKey)) {
        final applied = await ref.read(promotionsRepositoryProvider).apply(
              code: promotionCode,
              serviceAmount: serviceAmount,
              serviceId: serviceId,
            );
        if (!applied.success) {
          throw PromotionRejected(applied.message);
        }
        _appliedPromotions.add(appliedKey);
      }

      // Paraguay-only por ahora — ningún dominio de la app maneja multi-moneda todavía (mismo
      // criterio que el resto de la UI, que ya muestra "Gs." fijo en otras pantallas).
      await ref.read(paymentsRepositoryProvider).createPayment(
            professionalReferenceId: professionalReferenceId,
            serviceId: serviceId,
            currencyCode: 'PYG',
            paymentMethod: method.type,
            paymentProvider: method.provider,
            paymentMethodId: method.referenceId,
            promotionCode: hasPromo ? promotionCode : null,
            captchaToken: captchaToken,
          );
    });
  }
}

final payServiceControllerProvider =
    AsyncNotifierProvider<PayServiceController, void>(
  PayServiceController.new,
);
