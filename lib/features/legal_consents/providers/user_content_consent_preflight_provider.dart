import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/consent_declined_failure.dart';
import '../models/legal_document_type.dart';
import 'consent_required_bridge_provider.dart';
import 'legal_consents_repository_provider.dart';

/// Chequeo previo al `POST /services`, `POST /ratings` y `POST /ratings/professional-to-client`
/// (el backend los protege con `@RequiresActiveConsent(USER_CONTENT_LIABILITY_DISCLAIMER)`).
///
/// Si `GET /legal/consents/pending` lista el deslinde de responsabilidad por contenido, abre el
/// mismo flujo de aceptación que usa el `403 CONSENT_REQUIRED` (`ConsentRequiredBridge` →
/// `ConsentGateway` → `LegalConsentScreen`, que muestra el `contentUrl` y pide el check) y espera
/// el resultado. Si el usuario lo rechaza, el preflight lanza
/// [ConsentDeclinedFailure] y el caller no hace el POST.
///
/// Si no hay pendiente, o si la consulta falla (sin red, 5xx), sigue y deja que el
/// request real decida: si de verdad faltaba el consentimiento, el interceptor reacciona al 403 y
/// reintenta una vez.
typedef UserContentConsentPreflight = Future<void> Function();

final userContentConsentPreflightProvider =
    Provider<UserContentConsentPreflight>((ref) {
  return () async {
    try {
      final pending = await ref
          .read(legalConsentsRepositoryProvider)
          .fetchPendingConsents();
      final missing = pending.any(
        (version) =>
            version.documentType ==
            LegalDocumentType.userContentLiabilityDisclaimer,
      );
      if (!missing) return;
    } catch (_) {
      return;
    }
    final accepted =
        await ref.read(consentRequiredBridgeProvider).requestConsentAndWait();
    if (!accepted) throw const ConsentDeclinedFailure();
  };
});
