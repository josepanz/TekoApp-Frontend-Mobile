/// Rutas previas a la sesión del backend. La app es un cliente público: se identifica con
/// [clientIdHeader] y no lleva `Authorization` (ni secreto de cliente ni Bearer de usuario; el
/// backend responde 401 si llega un Bearer de usuario). `refresh-token` y `logout` se autentican
/// además con la cookie `refreshToken`.
library;

const clientIdHeader = 'X-Client-Id';

/// Comparadas contra `RequestOptions.path`: el path relativo de cada call-site, sin `/v1`.
const publicClientPaths = {
  '/auth/captcha-config',
  '/auth/login',
  '/auth/login/mfa',
  '/auth/create-password',
  '/auth/change-expired-password',
  '/auth/forgot-password',
  '/auth/nonce',
  '/auth/public-key',
  '/auth/refresh-token',
  '/auth/logout',
  '/auth/email/verify',
  '/auth/email/send-verification',
  '/auth/email/send-create-password',
  '/auth/email/send-password-reset',
  '/onboarding',
};
