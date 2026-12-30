// Suite: textos de dispositivo y última actividad
// Casos: CP-MOB-AUTH-018, CP-MOB-AUTH-019 (ver test/qa/casos/CP-AUTH.md)
// Tipo: unitaria   Prioridad: P2
// Precondiciones: catálogos es/en
// Trazabilidad: AUTH-1 sesiones por dispositivo; .agents/rules/datetime.md

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tekoapp_mobile/features/auth/widgets/session_labels.dart';
import 'package:tekoapp_mobile/l10n/app_localizations.dart';

void main() {
  final es = lookupAppLocalizations(const Locale('es'));
  final en = lookupAppLocalizations(const Locale('en'));
  final now = DateTime.utc(2026, 12, 30, 12);

  setUpAll(() async {
    await initializeDateFormatting('es');
    await initializeDateFormatting('en');
  });

  String ago(Duration elapsed) =>
      sessionLastActivityLabel(es, now.subtract(elapsed), now: now);

  test('nombra el dispositivo en el idioma activo', () {
    expect(sessionDeviceLabel(es, 'okhttp/4.12.0'), 'App móvil en Android');
    expect(sessionDeviceLabel(en, 'Dart/3.5 (dart:io)'), 'Mobile app');
    expect(sessionDeviceLabel(es, null), 'Dispositivo desconocido');
    expect(sessionDeviceLabel(en, null), 'Unknown device');
  });

  test('muestra la actividad reciente como tiempo transcurrido', () {
    expect(ago(const Duration(seconds: 30)), contains('hace un momento'));
    expect(ago(const Duration(minutes: -5)), contains('hace un momento'));
    expect(ago(const Duration(minutes: 1)), contains('hace 1 minuto'));
    expect(ago(const Duration(hours: 3)), contains('hace 3 horas'));
    expect(ago(const Duration(days: 2)), contains('hace 2 días'));
  });

  test('desde una semana muestra la fecha en hora de Paraguay', () {
    // Las 02:00 UTC del 10 son las 23:00 del 9 en Paraguay.
    final lastUsedAt = DateTime.utc(2026, 12, 10, 2);

    expect(
      sessionLastActivityLabel(es, lastUsedAt, now: now),
      'Última actividad: 9/12/2026',
    );
    expect(
      sessionLastActivityLabel(en, lastUsedAt, now: now),
      'Last active: 12/9/2026',
    );
  });
}
