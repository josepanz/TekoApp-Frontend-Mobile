import 'package:flutter_test/flutter_test.dart';
import 'package:tekoapp_mobile/features/professional_profile/models/professional_profile.dart';

Map<String, dynamic> _profileJson({
  required Map<String, dynamic> user,
  bool isLocationApproximate = true,
  Map<String, dynamic> extra = const {},
}) {
  return {
    'id': 2,
    'referenceId': 'prof-uuid-1',
    'categoryId': 3,
    'description': 'Plomero',
    'hourlyRate': 50000,
    'fixedRate': null,
    'skills': <String>[],
    'certifications': <String>[],
    'yearsOfExperience': 5,
    'status': 'APPROVED',
    'isAvailable': true,
    'isOnline': false,
    'verificationStatus': 'VERIFIED',
    'requiredDocumentsVerified': true,
    'currentLatitude': -25.26319,
    'currentLongitude': -57.57589,
    'isLocationApproximate': isLocationApproximate,
    'totalServices': 10,
    'averageRating': 4.5,
    'totalRatings': 8,
    'createdAt': '2026-01-01T00:00:00.000Z',
    'user': user,
    'category': {'id': 3, 'name': 'Plomería', 'slug': 'plomeria'},
    ...extra,
  };
}

void main() {
  group('ProfessionalProfile (S2-API3)', () {
    test(
        'vista pública: sin contacto ni estado de cuenta, ubicación aproximada',
        () {
      // Arrange
      final json = _profileJson(
        user: {
          'referenceId': 'user-uuid-10',
          'firstName': 'Ana',
          'lastName': 'Pérez',
          'avatarUrl': null,
        },
      );

      // Act
      final profile = ProfessionalProfile.fromJson(json);

      // Assert
      expect(profile.user.referenceId, 'user-uuid-10');
      expect(profile.user.email, isNull);
      expect(profile.user.phoneNumber, isNull);
      expect(profile.user.avatarUrl, isNull);
      expect(profile.isLocationApproximate, isTrue);
      expect(profile.isActive, isNull);
      expect(profile.changedReason, isNull);
    });

    test(
        'vista propia: contacto, ubicación exacta y motivo de la última transición',
        () {
      // Arrange
      final json = _profileJson(
        user: {
          'referenceId': 'user-uuid-10',
          'firstName': 'Ana',
          'lastName': 'Pérez',
          'avatarUrl': 'https://s3/firmada',
          'email': 'ana@example.com',
          'phoneNumber': '+595981111111',
        },
        isLocationApproximate: false,
        extra: {'isActive': false, 'changedReason': 'Documentación ilegible'},
      );

      // Act
      final profile = ProfessionalProfile.fromJson(json);

      // Assert
      expect(profile.user.email, 'ana@example.com');
      expect(profile.user.avatarUrl, 'https://s3/firmada');
      expect(profile.isLocationApproximate, isFalse);
      expect(profile.isActive, isFalse);
      expect(profile.changedReason, 'Documentación ilegible');
    });

    test('tolera claves que el backend anterior mandaba (userId, user.id)', () {
      // Arrange
      final json = _profileJson(
        user: {
          'id': 10,
          'referenceId': 'user-uuid-10',
          'firstName': 'Ana',
          'lastName': 'Pérez',
          'email': 'ana@example.com',
        },
        extra: {'userId': 10},
      );

      // Act & Assert
      expect(() => ProfessionalProfile.fromJson(json), returnsNormally);
    });
  });
}
