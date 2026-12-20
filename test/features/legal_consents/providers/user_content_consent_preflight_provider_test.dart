import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/features/legal_consents/data/legal_consents_repository.dart';
import 'package:tekoapp_mobile/features/legal_consents/models/consent_declined_failure.dart';
import 'package:tekoapp_mobile/features/legal_consents/models/legal_document_type.dart';
import 'package:tekoapp_mobile/features/legal_consents/models/legal_document_version.dart';
import 'package:tekoapp_mobile/features/legal_consents/providers/consent_required_bridge_provider.dart';
import 'package:tekoapp_mobile/features/legal_consents/providers/legal_consents_repository_provider.dart';
import 'package:tekoapp_mobile/features/legal_consents/providers/user_content_consent_preflight_provider.dart';

class _MockRepository extends Mock implements LegalConsentsRepository {}

LegalDocumentVersion _version(LegalDocumentType type) => LegalDocumentVersion(
      referenceId: 'ver-${type.name}',
      documentType: type,
      countryId: null,
      version: '1.0.0',
      contentUrl: 'https://tekoapp.com.py/legal/${type.name}',
      publishedAt: DateTime(2026, 12, 1),
      isActive: true,
    );

void main() {
  late _MockRepository repository;
  late ConsentRequiredBridge bridge;
  late ProviderContainer container;
  late int promptCount;

  setUp(() {
    repository = _MockRepository();
    bridge = ConsentRequiredBridge();
    promptCount = 0;
    container = ProviderContainer(
      overrides: [
        legalConsentsRepositoryProvider.overrideWithValue(repository),
        consentRequiredBridgeProvider.overrideWithValue(bridge),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(bridge.dispose);
  });

  /// Simula el `ConsentGateway`: responde al evento del puente con [accepted].
  void answerPrompt({required bool accepted}) {
    bridge.onConsentRequired.listen((_) {
      promptCount++;
      bridge.resolve(accepted);
    });
  }

  // CP-MOB-CUM-050..053
  test('sin pendientes sigue sin abrir el flujo de aceptación', () async {
    when(() => repository.fetchPendingConsents()).thenAnswer((_) async => []);
    answerPrompt(accepted: true);

    await container.read(userContentConsentPreflightProvider)();

    expect(promptCount, 0);
  });

  test('con otros documentos pendientes (no el deslinde) no interviene',
      () async {
    when(() => repository.fetchPendingConsents()).thenAnswer(
      (_) async => [_version(LegalDocumentType.termsOfService)],
    );
    answerPrompt(accepted: true);

    await container.read(userContentConsentPreflightProvider)();

    expect(promptCount, 0);
  });

  test('con el deslinde pendiente abre el flujo y sigue si el usuario acepta',
      () async {
    when(() => repository.fetchPendingConsents()).thenAnswer(
      (_) async => [
        _version(LegalDocumentType.userContentLiabilityDisclaimer),
      ],
    );
    answerPrompt(accepted: true);

    await container.read(userContentConsentPreflightProvider)();

    expect(promptCount, 1);
  });

  test('con el deslinde pendiente lanza ConsentDeclinedFailure si lo rechaza',
      () async {
    when(() => repository.fetchPendingConsents()).thenAnswer(
      (_) async => [
        _version(LegalDocumentType.userContentLiabilityDisclaimer),
      ],
    );
    answerPrompt(accepted: false);

    expect(
      container.read(userContentConsentPreflightProvider)(),
      throwsA(isA<ConsentDeclinedFailure>()),
    );
  });

  test('si falla la consulta de pendientes sigue y deja decidir al backend',
      () async {
    when(() => repository.fetchPendingConsents()).thenThrow(Exception('red'));
    answerPrompt(accepted: false);

    await container.read(userContentConsentPreflightProvider)();

    expect(promptCount, 0);
  });
}
