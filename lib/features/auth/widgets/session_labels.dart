import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../models/device_description.dart';

/// Nombre legible del dispositivo a partir de su `User-Agent`.
String sessionDeviceLabel(AppLocalizations l10n, String? userAgent) {
  final (:isApp, :browser, :system) = describeUserAgent(userAgent);
  final name = isApp ? l10n.sessionsDeviceApp : browser;
  if (name != null && system != null) {
    return l10n.sessionsDeviceOnSystem(name, system);
  }
  return name ?? system ?? l10n.sessionsDeviceUnknown;
}

/// Última actividad relativa a [now]; a partir de una semana se muestra la fecha en hora de
/// Paraguay (UTC-3 fijo, ver `.agents/rules/datetime.md`).
String sessionLastActivityLabel(
  AppLocalizations l10n,
  DateTime lastUsedAt, {
  required DateTime now,
}) {
  final elapsed = now.difference(lastUsedAt);
  // Incluye las diferencias negativas por un reloj del teléfono atrasado.
  if (elapsed.inMinutes < 1) return l10n.sessionsActivityNow;
  if (elapsed.inHours < 1) {
    return l10n.sessionsActivityMinutes(elapsed.inMinutes);
  }
  if (elapsed.inDays < 1) return l10n.sessionsActivityHours(elapsed.inHours);
  if (elapsed.inDays < 7) return l10n.sessionsActivityDays(elapsed.inDays);
  final paraguay = lastUsedAt.toUtc().subtract(const Duration(hours: 3));
  return l10n.sessionsActivityDate(
    DateFormat.yMd(l10n.localeName).format(paraguay),
  );
}
