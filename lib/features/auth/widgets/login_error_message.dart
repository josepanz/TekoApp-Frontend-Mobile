import '../../../l10n/app_localizations.dart';
import '../models/login_failure.dart';

/// Mensaje de un error de login, compartido por el formulario y el paso del segundo factor.
String loginErrorMessage(AppLocalizations l10n, Object? error) {
  return switch (error) {
    InvalidCredentialsFailure() => l10n.loginErrorInvalidCredentials,
    AccountLockedFailure(:final retryAfterMinutes) => retryAfterMinutes == null
        ? l10n.loginErrorAccountLockedNoTime
        : l10n.loginErrorAccountLocked(retryAfterMinutes),
    RateLimitedFailure(:final retryAfterSeconds) => retryAfterSeconds == null
        ? l10n.loginErrorRateLimitedNoTime
        : l10n.loginErrorRateLimited(retryAfterSeconds),
    AccountBlockedFailure() => l10n.loginErrorAccountBlocked,
    CaptchaRequiredFailure() => l10n.captchaErrorRequired,
    CaptchaUnavailableFailure() => l10n.captchaErrorUnavailable,
    MfaInvalidCodeFailure() => l10n.mfaErrorInvalidCode,
    MfaChallengeExpiredFailure() => l10n.mfaLoginExpired,
    NoConnectionFailure() => l10n.loginErrorNoConnection,
    _ => l10n.loginErrorServiceUnavailable,
  };
}
