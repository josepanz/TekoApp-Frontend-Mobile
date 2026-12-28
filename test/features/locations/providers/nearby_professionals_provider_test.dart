// Suite: profesionales cercanos (carga y eventos de ubicación)
// Casos: sin CP- dedicado; cubierto por el inventario del informe
// Tipo: unitaria (provider)   Prioridad: P2
// Precondiciones: socket y repositorio falsos
// Trazabilidad: M8 tracking en vivo
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/auth/access_token_reader_provider.dart';
import 'package:tekoapp_mobile/core/location/current_location_provider.dart';
import 'package:tekoapp_mobile/core/realtime/locations_socket_service.dart';
import 'package:tekoapp_mobile/features/locations/data/locations_repository.dart';
import 'package:tekoapp_mobile/features/locations/models/nearby_professional.dart';
import 'package:tekoapp_mobile/features/locations/providers/locations_repository_provider.dart';
import 'package:tekoapp_mobile/features/locations/providers/locations_socket_provider.dart';
import 'package:tekoapp_mobile/features/locations/providers/nearby_professionals_provider.dart';

class _MockLocationsRepository extends Mock implements LocationsRepository {}

class _FakeLocationsSocketService implements LocationsSocketService {
  final locationController =
      StreamController<ProfessionalLocationUpdate>.broadcast();
  bool connected = false;

  @override
  Stream<LocationsSocketConnectionState> get connectionState =>
      const Stream.empty();

  @override
  void connect(String accessToken) => connected = true;

  @override
  void disconnect() => connected = false;

  @override
  void emitUpdateLocation({
    required double latitude,
    required double longitude,
  }) {}

  @override
  Stream<ProfessionalLocationUpdate> get locationUpdates =>
      locationController.stream;

  void emit(ProfessionalLocationUpdate update) =>
      locationController.add(update);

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

const _professional = NearbyProfessional(
  id: 1,
  referenceId: 'prof-ref-1',
  categoryId: 3,
  description: 'Plomero',
  hourlyRate: 50000,
  latitude: -25.29,
  longitude: -57.62,
  distanceKm: 1.2,
  isOnline: true,
  isAvailable: true,
  averageRating: 4.5,
);

void main() {
  late _MockLocationsRepository repository;
  late _FakeLocationsSocketService socket;
  late ProviderContainer container;

  setUp(() {
    repository = _MockLocationsRepository();
    socket = _FakeLocationsSocketService();
    when(
      () => repository.fetchNearby(
        latitude: any(named: 'latitude'),
        longitude: any(named: 'longitude'),
      ),
    ).thenAnswer((_) async => [_professional]);

    container = ProviderContainer(
      overrides: [
        locationsRepositoryProvider.overrideWithValue(repository),
        locationsSocketServiceProvider.overrideWithValue(socket),
        currentPositionFetcherProvider.overrideWithValue(
          () async => const DeviceLatLng(latitude: -25.3, longitude: -57.6),
        ),
        accessTokenReaderProvider.overrideWithValue(
          () async => 'a-real-token',
        ),
      ],
    );
  });

  tearDown(() => container.dispose());

  test(
    'carga la lista de profesionales cercanos usando la posición actual y conecta el socket',
    () async {
      // Act
      final result = await container.read(
        nearbyProfessionalsControllerProvider.future,
      );

      // Assert
      expect(result, [_professional]);
      verify(
        () => repository.fetchNearby(latitude: -25.3, longitude: -57.6),
      ).called(1);
      expect(socket.connected, true);
    },
  );

  test(
    'actualiza la posición de un profesional cuando llega un evento en vivo',
    () async {
      // Arrange
      await container.read(nearbyProfessionalsControllerProvider.future);

      // Act
      socket.emit(
        const ProfessionalLocationUpdate(
          professionalReferenceId: 'prof-ref-1',
          latitude: -25.1,
          longitude: -57.1,
        ),
      );
      await pumpEventQueue();
      final updated =
          container.read(nearbyProfessionalsControllerProvider).value!;

      // Assert
      expect(updated.single.latitude, -25.1);
      expect(updated.single.longitude, -57.1);
    },
  );

  test('ignora eventos de profesionales que no están en la lista', () async {
    // Arrange
    await container.read(nearbyProfessionalsControllerProvider.future);

    // Act
    socket.emit(
      const ProfessionalLocationUpdate(
        professionalReferenceId: 'otro-uuid',
        latitude: -1,
        longitude: -1,
      ),
    );
    await pumpEventQueue();
    final state = container.read(nearbyProfessionalsControllerProvider).value!;

    // Assert
    expect(state, [_professional]);
  });

  test('deja de escuchar al descartarse y no duplica al recargar', () async {
    // Arrange
    await container.read(nearbyProfessionalsControllerProvider.future);

    // Act
    container.invalidate(nearbyProfessionalsControllerProvider);
    await container.read(nearbyProfessionalsControllerProvider.future);
    container.dispose();

    // Assert
    expect(socket.locationController.hasListener, isFalse);
  });
}
