import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';
import 'package:tekoapp_mobile/core/api_client/api_client_provider.dart';
import 'package:tekoapp_mobile/features/legal_consents/models/consent_declined_failure.dart';
import 'package:tekoapp_mobile/features/legal_consents/providers/user_content_consent_preflight_provider.dart';
import 'package:tekoapp_mobile/features/services/providers/request_service_controller_provider.dart';

class _MockDio extends Mock implements Dio {}

void main() {
  late _MockDio dio;
  late ProviderContainer container;

  setUp(() {
    dio = _MockDio();
    when(() => dio.interceptors).thenReturn(Interceptors());
    container = ProviderContainer(
      overrides: [apiClientProvider.overrideWithValue(ApiClient(dio: dio))],
    );
  });

  tearDown(() => container.dispose());

  test('crea el servicio y queda en estado exitoso', () async {
    // Arrange
    when(
      () =>
          dio.post<Map<String, dynamic>>('/services', data: any(named: 'data')),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: '/services'),
        data: {
          'id': 1,
          'referenceId': 'service-uuid-1',
          'userId': 1,
          'professionalId': null,
          'categoryId': 3,
          'serviceTypeId': 4,
          'title': 'Reparación',
          'description': 'desc',
          'status': 'PENDING',
          'latitude': -25.2,
          'longitude': -57.5,
          'address': 'Calle 1',
          'isLocationApproximate': false,
          'images': <String>[],
          'isUrgent': false,
          'createdAt': '2026-08-08T10:00:00.000Z',
          'users': {
            'id': 10,
            'referenceId': 'client-uuid-1',
            'firstName': 'Ana',
            'lastName': 'Gómez',
            'email': 'ana@example.com',
          },
        },
      ),
    );

    // Act
    await container.read(requestServiceControllerProvider.notifier).submit(
          title: 'Reparación',
          description: 'desc',
          categoryId: 3,
          serviceTypeId: 4,
          latitude: -25.2,
          longitude: -57.5,
          address: 'Calle 1',
        );

    // Assert
    final state = container.read(requestServiceControllerProvider);
    expect(state.hasError, isFalse);
    expect(state.isLoading, isFalse);
  });

  test('deja un error de validación cuando el backend responde 400', () async {
    // Arrange
    when(
      () =>
          dio.post<Map<String, dynamic>>('/services', data: any(named: 'data')),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/services'),
        response: Response(
          requestOptions: RequestOptions(path: '/services'),
          statusCode: 400,
        ),
      ),
    );

    // Act
    await container.read(requestServiceControllerProvider.notifier).submit(
          title: 'Reparación',
          description: 'desc',
          categoryId: 3,
          serviceTypeId: 4,
          latitude: -25.2,
          longitude: -57.5,
          address: 'Calle 1',
        );

    // Assert
    final state = container.read(requestServiceControllerProvider);
    expect(state.hasError, isTrue);
  });
  // CP-MOB-CUM-030..031 (W4, M9): disclosure de IA post-hoc, best-effort.
  Response<Map<String, dynamic>> createdService() => Response(
        requestOptions: RequestOptions(path: '/services'),
        data: {
          'id': 1,
          'referenceId': 'service-uuid-1',
          'userId': 1,
          'categoryId': 3,
          'serviceTypeId': 4,
          'title': 'Reparación',
          'description': 'desc',
          'status': 'PENDING',
          'latitude': -25.2,
          'longitude': -57.5,
          'address': 'Calle 1',
          'isLocationApproximate': false,
          'images': <String>[],
          'isUrgent': false,
          'createdAt': '2026-08-08T10:00:00.000Z',
          'users': {
            'id': 10,
            'referenceId': 'client-uuid-1',
            'firstName': 'Ana',
            'lastName': 'Gómez',
            'email': 'ana@example.com',
          },
        },
      );

  Future<void> submitAiAssisted() =>
      container.read(requestServiceControllerProvider.notifier).submit(
            title: 'Reparación',
            description: 'desc',
            categoryId: 3,
            serviceTypeId: 4,
            latitude: -25.2,
            longitude: -57.5,
            address: 'Calle 1',
            aiAssisted: true,
            aiNote: 'redactado con IA',
          );

  test('con aiAssisted declara el disclosure sobre el servicio creado',
      () async {
    when(
      () =>
          dio.post<Map<String, dynamic>>('/services', data: any(named: 'data')),
    ).thenAnswer((_) async => createdService());
    when(
      () => dio.put<Map<String, dynamic>>(
        '/ai-disclosures',
        data: any(named: 'data'),
      ),
    ).thenThrow(
      DioException(requestOptions: RequestOptions(path: '/ai-disclosures')),
    );

    await submitAiAssisted();

    final sent = verify(
      () => dio.put<Map<String, dynamic>>(
        '/ai-disclosures',
        data: captureAny(named: 'data'),
      ),
    ).captured.single as Map<String, dynamic>;
    expect(sent['entityReferenceId'], 'service-uuid-1');
    expect(sent['note'], 'redactado con IA');
    // Aunque el disclosure falle (sin red), el pedido ya creado no se marca como error.
    expect(container.read(requestServiceControllerProvider).hasError, isFalse);
  });

  test('sin aiAssisted no llama a /ai-disclosures', () async {
    when(
      () =>
          dio.post<Map<String, dynamic>>('/services', data: any(named: 'data')),
    ).thenAnswer((_) async => createdService());

    await container.read(requestServiceControllerProvider.notifier).submit(
          title: 'Reparación',
          description: 'desc',
          categoryId: 3,
          serviceTypeId: 4,
          latitude: -25.2,
          longitude: -57.5,
          address: 'Calle 1',
        );

    verifyNever(
      () => dio.put<Map<String, dynamic>>(
        '/ai-disclosures',
        data: any(named: 'data'),
      ),
    );
  });

  // CP-MOB-CUM-054: el deslinde de contenido se pide antes del POST /services.
  test(
      'si el usuario rechaza el deslinde no hace el POST y deja ConsentDeclinedFailure',
      () async {
    final declined = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(ApiClient(dio: dio)),
        userContentConsentPreflightProvider.overrideWithValue(
          () async => throw const ConsentDeclinedFailure(),
        ),
      ],
    );
    addTearDown(declined.dispose);

    await declined.read(requestServiceControllerProvider.notifier).submit(
          title: 'Reparación',
          description: 'desc',
          categoryId: 3,
          serviceTypeId: 4,
          latitude: -25.2,
          longitude: -57.5,
          address: 'Calle 1',
        );

    final state = declined.read(requestServiceControllerProvider);
    expect(state.error, isA<ConsentDeclinedFailure>());
    verifyNever(
      () =>
          dio.post<Map<String, dynamic>>('/services', data: any(named: 'data')),
    );
  });
}
