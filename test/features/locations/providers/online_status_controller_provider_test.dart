// Suite: controlador de estado en línea del profesional
// Casos: sin CP- dedicado; cubierto por el inventario del informe
// Tipo: unitaria (provider)   Prioridad: P2
// Precondiciones: socket y repositorio falsos
// Trazabilidad: M8 tracking en vivo
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';
import 'package:tekoapp_mobile/core/api_client/api_client_provider.dart';
import 'package:tekoapp_mobile/core/auth/access_token_reader_provider.dart';
import 'package:tekoapp_mobile/core/location/current_location_provider.dart';
import 'package:tekoapp_mobile/core/realtime/locations_socket_service.dart';
import 'package:tekoapp_mobile/features/locations/providers/locations_socket_provider.dart';
import 'package:tekoapp_mobile/features/locations/providers/online_status_controller_provider.dart';
import 'package:tekoapp_mobile/features/professional_profile/models/professional_profile.dart';
import 'package:tekoapp_mobile/features/professional_profile/models/professional_status.dart';
import 'package:tekoapp_mobile/features/professional_profile/providers/my_professional_profile_provider.dart';

class _MockDio extends Mock implements Dio {}

class _FakeLocationsSocketService implements LocationsSocketService {
  final locationController =
      StreamController<ProfessionalLocationUpdate>.broadcast();
  bool connected = false;
  String? tokenUsed;
  final emitted = <Map<String, double>>[];

  @override
  Stream<LocationsSocketConnectionState> get connectionState =>
      const Stream.empty();

  @override
  void connect(String accessToken) {
    connected = true;
    tokenUsed = accessToken;
  }

  @override
  void disconnect() => connected = false;

  @override
  void emitUpdateLocation({
    required double latitude,
    required double longitude,
  }) {
    emitted.add({'latitude': latitude, 'longitude': longitude});
  }

  @override
  Stream<ProfessionalLocationUpdate> get locationUpdates =>
      locationController.stream;

  @override
  void subscribeToProfessional(String professionalId) {}

  @override
  void unsubscribeFromProfessional(String professionalId) {}

  @override
  Stream<ProfessionalLocationUpdate> get exactLocationUpdates =>
      const Stream.empty();

  @override
  Stream<LocationsSubscriptionError> get subscriptionErrors =>
      const Stream.empty();
}

final _profile = ProfessionalProfile(
  id: 1,
  referenceId: 'prof-ref-1',
  userId: 10,
  categoryId: 3,
  description: 'desc',
  hourlyRate: 50000,
  skills: const [],
  certifications: const [],
  yearsOfExperience: 5,
  status: ProfessionalStatus.approved,
  isAvailable: true,
  isOnline: false,
  verificationStatus: 'VERIFIED',
  requiredDocumentsVerified: true,
  totalServices: 10,
  averageRating: 4.5,
  totalRatings: 8,
  createdAt: DateTime.utc(2026, 1, 1),
  user: const ProfessionalUserSummary(
    id: 10,
    email: 'profesional@example.com',
    firstName: 'Ana',
    lastName: 'Pérez',
  ),
  category: const ProfessionalCategorySummary(
    id: 3,
    name: 'Plomería',
    slug: 'plomeria',
  ),
);

void main() {
  late _MockDio dio;
  late _FakeLocationsSocketService socket;
  late StreamController<DeviceLatLng> positionController;
  late ProviderContainer container;

  setUp(() {
    dio = _MockDio();
    when(() => dio.interceptors).thenReturn(Interceptors());
    socket = _FakeLocationsSocketService();
    positionController = StreamController<DeviceLatLng>.broadcast();

    container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(ApiClient(dio: dio)),
        myProfessionalProfileProvider.overrideWith((ref) async => _profile),
        locationsSocketServiceProvider.overrideWithValue(socket),
        ensureLocationPermissionProvider.overrideWithValue(() async {}),
        accessTokenReaderProvider.overrideWithValue(
          () async => 'a-real-token',
        ),
        devicePositionStreamProvider.overrideWithValue(
          () => positionController.stream,
        ),
      ],
    );
  });

  tearDown(() {
    container.dispose();
    positionController.close();
  });

  test('el estado inicial refleja isOnline del perfil profesional', () async {
    // Act
    final result = await container.read(
      onlineStatusControllerProvider.future,
    );

    // Assert
    expect(result, false);
  });

  test(
    'setOnline(true) conecta el socket y emite cada posición nueva',
    () async {
      // Arrange
      when(
        () => dio.patch<void>('/locations/online', data: {'isOnline': true}),
      ).thenAnswer(
        (_) async =>
            Response(requestOptions: RequestOptions(path: '/locations/online')),
      );
      await container.read(onlineStatusControllerProvider.future);
      final notifier = container.read(onlineStatusControllerProvider.notifier);

      // Act
      await notifier.setOnline(true);
      positionController.add(
        const DeviceLatLng(latitude: -25.3, longitude: -57.6),
      );
      await Future<void>.delayed(Duration.zero);

      // Assert
      expect(container.read(onlineStatusControllerProvider).value, true);
      expect(socket.connected, true);
      expect(socket.tokenUsed, 'a-real-token');
      expect(socket.emitted, [
        {'latitude': -25.3, 'longitude': -57.6},
      ]);
    },
  );

  test('setOnline(false) desconecta el socket', () async {
    // Arrange — primero online, para que el controller tenga una conexión activa que cerrar
    when(
      () => dio.patch<void>('/locations/online', data: {'isOnline': true}),
    ).thenAnswer(
      (_) async =>
          Response(requestOptions: RequestOptions(path: '/locations/online')),
    );
    when(
      () => dio.patch<void>('/locations/online', data: {'isOnline': false}),
    ).thenAnswer(
      (_) async =>
          Response(requestOptions: RequestOptions(path: '/locations/online')),
    );
    await container.read(onlineStatusControllerProvider.future);
    final notifier = container.read(onlineStatusControllerProvider.notifier);
    await notifier.setOnline(true);

    // Act
    await notifier.setOnline(false);

    // Assert
    expect(container.read(onlineStatusControllerProvider).value, false);
    expect(socket.connected, false);
  });

  test('si el backend rechaza el cambio, el estado queda en error', () async {
    // Arrange
    when(
      () => dio.patch<void>('/locations/online', data: {'isOnline': true}),
    ).thenThrow(
      DioException(requestOptions: RequestOptions(path: '/locations/online')),
    );
    await container.read(onlineStatusControllerProvider.future);
    final notifier = container.read(onlineStatusControllerProvider.notifier);

    // Act
    await notifier.setOnline(true);

    // Assert
    expect(container.read(onlineStatusControllerProvider).hasError, true);
    expect(socket.connected, false);
  });
}
