// Suite: controlador de estado en línea del profesional
// Casos: CP-MOB-LOC-016..017 (ver test/qa/casos/CP-LOC.md)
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
  final connectionController =
      StreamController<LocationsSocketConnectionState>.broadcast();
  bool connected = false;
  int connectCalls = 0;
  String? tokenUsed;
  final emitted = <Map<String, double>>[];

  @override
  Stream<LocationsSocketConnectionState> get connectionState =>
      connectionController.stream;

  @override
  void connect(String accessToken) {
    connected = true;
    connectCalls++;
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
  isLocationApproximate: false,
  totalServices: 10,
  averageRating: 4.5,
  totalRatings: 8,
  createdAt: DateTime.utc(2026, 1, 1),
  user: const ProfessionalUserSummary(
    referenceId: 'user-ref-10',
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

final _onlineProfile = ProfessionalProfile(
  id: 1,
  referenceId: 'prof-ref-1',
  categoryId: 3,
  description: 'desc',
  hourlyRate: 50000,
  skills: const [],
  certifications: const [],
  yearsOfExperience: 5,
  status: ProfessionalStatus.approved,
  isAvailable: true,
  isOnline: true,
  verificationStatus: 'VERIFIED',
  requiredDocumentsVerified: true,
  isLocationApproximate: false,
  totalServices: 10,
  averageRating: 4.5,
  totalRatings: 8,
  createdAt: DateTime.utc(2026, 1, 1),
  user: const ProfessionalUserSummary(
    referenceId: 'user-ref-10',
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

  group('emisión al arrancar en línea y corte del socket', () {
    late ProviderContainer online;
    late bool permissionDenied;

    const position = DeviceLatLng(latitude: -25.3, longitude: -57.6);

    setUp(() {
      permissionDenied = false;
      online = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(ApiClient(dio: dio)),
          myProfessionalProfileProvider
              .overrideWith((ref) async => _onlineProfile),
          locationsSocketServiceProvider.overrideWithValue(socket),
          ensureLocationPermissionProvider.overrideWithValue(() async {
            if (permissionDenied) throw const LocationPermissionDeniedFailure();
          }),
          accessTokenReaderProvider.overrideWithValue(
            () async => 'a-real-token',
          ),
          devicePositionStreamProvider.overrideWithValue(
            () => positionController.stream,
          ),
        ],
      );
      addTearDown(online.dispose);
      when(
        () => dio.patch<void>('/locations/online', data: any(named: 'data')),
      ).thenAnswer(
        (_) async =>
            Response(requestOptions: RequestOptions(path: '/locations/online')),
      );
    });

    Future<void> start() async {
      await online.read(onlineStatusControllerProvider.future);
      await pumpEventQueue();
    }

    OnlineStatusController notifier() =>
        online.read(onlineStatusControllerProvider.notifier);

    bool stopped() => online.read(locationEmissionStoppedProvider);

    Future<void> emit() async {
      positionController.add(position);
      await pumpEventQueue();
    }

    Future<void> loseSocket() async {
      socket.connectionController.add(LocationsSocketConnectionState.error);
      await pumpEventQueue();
    }

    test('si el perfil ya está en línea arranca la emisión', () async {
      await start();
      await emit();

      expect(socket.connectCalls, 1);
      expect(socket.emitted, hasLength(1));
      expect(stopped(), isFalse);
    });

    test('tocar el switch después no arranca dos veces', () async {
      await start();

      await notifier().setOnline(true);
      await emit();

      expect(socket.connectCalls, 1);
      expect(socket.emitted, hasLength(1));
    });

    test('apagar mientras arranca no deja la emisión prendida', () async {
      await online.read(onlineStatusControllerProvider.future);

      await notifier().setOnline(false);
      await pumpEventQueue();
      await emit();

      expect(socket.connected, isFalse);
      expect(socket.emitted, isEmpty);
    });

    test('sin permiso de ubicación avisa que no se está emitiendo', () async {
      permissionDenied = true;

      await start();

      expect(online.read(onlineStatusControllerProvider).value, isTrue);
      expect(stopped(), isTrue);
    });

    test('si el socket se rinde avisa y no pasa a offline en el backend',
        () async {
      await start();

      await loseSocket();
      await emit();

      expect(stopped(), isTrue);
      expect(online.read(onlineStatusControllerProvider).value, isTrue);
      expect(socket.emitted, isEmpty);
      verifyNever(
        () => dio.patch<void>('/locations/online', data: any(named: 'data')),
      );
    });

    test('reintentar vuelve a conectar y a emitir', () async {
      await start();
      await loseSocket();

      await notifier().retryEmission();
      await emit();

      expect(socket.connectCalls, 2);
      expect(socket.emitted, hasLength(1));
      expect(stopped(), isFalse);
    });

    test('pasar a offline limpia el aviso', () async {
      await start();
      await loseSocket();

      await notifier().setOnline(false);

      expect(stopped(), isFalse);
    });
  });
}
