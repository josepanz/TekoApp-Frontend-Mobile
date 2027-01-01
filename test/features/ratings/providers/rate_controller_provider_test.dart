import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';
import 'package:tekoapp_mobile/core/api_client/api_client_provider.dart';
import 'package:tekoapp_mobile/features/legal_consents/models/consent_declined_failure.dart';
import 'package:tekoapp_mobile/features/legal_consents/providers/user_content_consent_preflight_provider.dart';
import 'package:tekoapp_mobile/features/ratings/providers/rate_controller_provider.dart';

class _MockDio extends Mock implements Dio {}

void main() {
  late _MockDio dio;
  late ProviderContainer container;
  late int preflightCalls;

  Response<Map<String, dynamic>> ratingResponse(String path) => Response(
        requestOptions: RequestOptions(path: path),
        data: {
          'id': 1,
          'referenceId': 'rating-uuid-1',
          'userId': 1,
          'professionalId': 2,
          'type': 'CLIENT_TO_PROFESSIONAL',
          'rating': 5,
          'review': 'Excelente',
          'isAnonymous': false,
          'isReported': false,
          'isActive': true,
          'createdAt': '2026-12-20T10:00:00.000Z',
        },
      );

  ProviderContainer build(UserContentConsentPreflight preflight) {
    final c = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(ApiClient(dio: dio)),
        userContentConsentPreflightProvider.overrideWithValue(() {
          preflightCalls++;
          return preflight();
        }),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  setUp(() {
    dio = _MockDio();
    when(() => dio.interceptors).thenReturn(Interceptors());
    preflightCalls = 0;
  });

  // CP-MOB-CUM-055: el deslinde se pide antes de POST /ratings y
  // POST /ratings/professional-to-client.
  test('rateProfessional pasa por el preflight antes del POST /ratings',
      () async {
    when(
      () =>
          dio.post<Map<String, dynamic>>('/ratings', data: any(named: 'data')),
    ).thenAnswer((_) async => ratingResponse('/ratings'));
    container = build(() async {});

    await container.read(rateControllerProvider.notifier).rateProfessional(
          professionalReferenceId: 'pro-1',
          serviceId: 'svc-1',
          rating: 5,
        );

    expect(preflightCalls, 1);
    expect(container.read(rateControllerProvider).hasError, isFalse);
    verify(
      () =>
          dio.post<Map<String, dynamic>>('/ratings', data: any(named: 'data')),
    ).called(1);
  });

  test('rateProfessional no hace el POST si el usuario rechaza el deslinde',
      () async {
    container = build(() async => throw const ConsentDeclinedFailure());

    await container.read(rateControllerProvider.notifier).rateProfessional(
          professionalReferenceId: 'pro-1',
          serviceId: 'svc-1',
          rating: 5,
        );

    expect(
      container.read(rateControllerProvider).error,
      isA<ConsentDeclinedFailure>(),
    );
    verifyNever(
      () =>
          dio.post<Map<String, dynamic>>('/ratings', data: any(named: 'data')),
    );
  });

  test('rateClient no hace el POST si el usuario rechaza el deslinde',
      () async {
    container = build(() async => throw const ConsentDeclinedFailure());

    await container.read(rateControllerProvider.notifier).rateClient(
          clientReferenceId: 'cli-1',
          serviceId: 'svc-1',
          rating: 4,
        );

    expect(
      container.read(rateControllerProvider).error,
      isA<ConsentDeclinedFailure>(),
    );
    verifyNever(
      () => dio.post<Map<String, dynamic>>(
        '/ratings/professional-to-client',
        data: any(named: 'data'),
      ),
    );
  });
}
