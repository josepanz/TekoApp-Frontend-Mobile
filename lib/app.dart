import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/auth/session_provider.dart';
import 'core/auth/session_state.dart';
import 'core/locale/locale_provider.dart';
import 'core/theme/app_theme.dart';
import 'core/update/update_check_gateway.dart';
import 'features/account_deletion/widgets/account_deletion_screen.dart';
import 'features/budgets/widgets/additional_budgets.dart';
import 'features/budgets/widgets/budget_builder_screen.dart';
import 'features/budgets/widgets/budget_comparison_screen.dart';
import 'features/contracts/widgets/contract_preview_screen.dart';
import 'features/contracts/widgets/my_contracts_screen.dart';
import 'features/notifications/widgets/push_notification_gateway.dart';
import 'features/auth/widgets/login_screen.dart';
import 'features/auth/widgets/mfa_login_screen.dart';
import 'features/auth/widgets/register_screen.dart';
import 'features/auth/widgets/sessions_screen.dart';
import 'features/auth/widgets/two_step_verification_screen.dart';
import 'features/home/widgets/home_screen.dart';
import 'features/legal_consents/widgets/consent_gateway.dart';
import 'features/legal_consents/widgets/legal_consent_screen.dart';
import 'features/legal_consents/widgets/privacy_and_data_screen.dart';
import 'features/locations/widgets/nearby_professionals_map_screen.dart';
import 'features/payments/widgets/add_payment_method_screen.dart';
import 'features/payments/widgets/pay_service_screen.dart';
import 'features/payments/widgets/payment_detail_screen.dart';
import 'features/payments/widgets/payment_history_screen.dart';
import 'features/payments/widgets/payment_methods_screen.dart';
import 'features/professional_documents/widgets/my_documents_screen.dart';
import 'features/professional_portfolio/widgets/my_portfolio_screen.dart';
import 'features/professional_profile/providers/my_professional_profile_provider.dart';
import 'features/professional_profile/widgets/professional_home_screen.dart';
import 'features/professional_profile/widgets/professional_onboarding_screen.dart';
import 'features/profile/widgets/profile_screen.dart';
import 'features/ratings/widgets/my_rating_stats_screen.dart';
import 'features/ratings/widgets/professional_rating_stats_screen.dart';
import 'features/services/widgets/my_services_screen.dart';
import 'features/services/widgets/professional_services_screen.dart';
import 'features/services/widgets/request_service_screen.dart';
import 'features/services/widgets/service_detail_screen.dart';
import 'l10n/app_localizations.dart';

/// Rutas que requieren sesión (ver `core/auth/session_provider.dart`) — se comparan contra
/// `state.fullPath` (la plantilla, ej. `/mis-servicios/:id`), no `state.matchedLocation` (que trae
/// el valor real del parámetro interpolado, distinto en cada visita).
const _protectedPaths = {
  '/',
  '/perfil',
  '/perfil/privacidad-y-datos',
  '/perfil/eliminar-cuenta',
  '/perfil/sesiones',
  '/perfil/dos-pasos',
  '/legal/consentimiento',
  '/solicitar',
  '/mapa/cercanos',
  '/mis-servicios',
  '/mis-servicios/:id',
  '/mis-servicios/:id/solicitudes/:requestId/presupuestos',
  '/servicios/:serviceId/solicitudes/:requestId/presupuesto',
  '/contratos',
  '/contratos/:referenceId',
  '/mis-calificaciones',
  '/profesional',
  '/profesional/onboarding',
  '/profesional/mis-servicios',
  '/profesional/mis-documentos',
  '/profesional/mi-portafolio',
  '/profesional/mis-calificaciones',
  '/pagos/metodos',
  '/pagos/metodos/nuevo',
  '/pagos/historial',
  '/pagos/historial/:id',
  '/pagos/pagar/:serviceId',
};

/// Rutas de modo profesional que requieren un perfil profesional YA activo — `/profesional/
/// onboarding` queda afuera a propósito (es el destino del redirect cuando no hay perfil, incluir
/// esta ruta acá causaría un loop).
const _professionalGatedPaths = {
  '/profesional',
  '/profesional/mis-servicios',
  '/profesional/mis-documentos',
  '/profesional/mi-portafolio',
  '/profesional/mis-calificaciones',
  '/servicios/:serviceId/solicitudes/:requestId/presupuesto',
};

/// Puente `sessionProvider` (Riverpod) → `Listenable` (lo que espera `GoRouter.refreshListenable`)
/// — cuando la sesión cambia, `go_router` reevalúa `redirect` para la ruta ACTUAL sin recrear el
/// router ni resetear el stack de navegación (a diferencia de reconstruir el `GoRouter` entero).
class _SessionRefreshListenable extends ChangeNotifier {
  void notify() => notifyListeners();
}

/// El `GoRouter` se construye una sola vez (`Provider`, no se reconstruye al cambiar la sesión).
/// El logout dispara el redirect automáticamente: al pasar a `SessionUnauthenticated` estando en
/// `/perfil` (protegida), `refreshListenable` hace que `go_router` reevalúe y redirija solo. El
/// login sí necesita navegación explícita (`LoginScreen` hace `context.go('/')`) porque `/login`
/// no es una ruta protegida — no hay una regla de "ya autenticado, salir de acá" todavía.
final routerProvider = Provider<GoRouter>((ref) {
  final refreshListenable = _SessionRefreshListenable();
  ref.listen<SessionState>(sessionProvider, (previous, next) {
    refreshListenable.notify();
  });
  ref.onDispose(refreshListenable.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refreshListenable,
    redirect: (context, state) async {
      final session = ref.read(sessionProvider);
      final path = state.fullPath ?? state.matchedLocation;
      final isProtected = _protectedPaths.contains(path);
      if (!isProtected) return null;
      if (session is! SessionAuthenticated) {
        // 5xx/sin conexión NUNCA implica "no hay sesión" (ver specs/auth-and-session.md) — la
        // propia pantalla muestra el estado de error, no se redirige a login.
        if (session is SessionServiceUnavailable) return null;
        // SessionUnknown (todavía resolviendo GET /auth/scope al abrir la app) se trata igual
        // que sin sesión — solo importa si el usuario aterriza directo en una ruta protegida
        // antes de que la sesión inicial resuelva (deep linking, fuera de alcance hoy).
        return '/login';
      }

      if (_professionalGatedPaths.contains(path)) {
        try {
          final profile = await ref.read(myProfessionalProfileProvider.future);
          if (profile == null) return '/profesional/onboarding';
        } catch (_) {
          // Servicio de perfiles no disponible — dejar pasar, `ProfessionalHomeScreen` muestra
          // su propio estado de error (mismo criterio que `SessionServiceUnavailable`).
        }
      }
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      // El desafío viaja en `extra` (nunca en la URL); sin él no hay nada que completar.
      GoRoute(
        path: '/login/mfa',
        redirect: (context, state) => state.extra is String ? null : '/login',
        builder: (context, state) =>
            MfaLoginScreen(mfaToken: state.extra! as String),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/perfil',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/perfil/privacidad-y-datos',
        builder: (context, state) => const PrivacyAndDataScreen(),
      ),
      GoRoute(
        path: '/perfil/eliminar-cuenta',
        builder: (context, state) => const AccountDeletionScreen(),
      ),
      GoRoute(
        path: '/perfil/sesiones',
        builder: (context, state) => const SessionsScreen(),
      ),
      GoRoute(
        path: '/perfil/dos-pasos',
        builder: (context, state) => const TwoStepVerificationScreen(),
      ),
      GoRoute(
        path: '/legal/consentimiento',
        builder: (context, state) => const LegalConsentScreen(),
      ),
      GoRoute(
        path: '/solicitar',
        builder: (context, state) => const RequestServiceScreen(),
      ),
      GoRoute(
        path: '/mapa/cercanos',
        builder: (context, state) => const NearbyProfessionalsMapScreen(),
      ),
      GoRoute(
        path: '/mis-servicios',
        builder: (context, state) => const MyServicesScreen(),
      ),
      GoRoute(
        path: '/mis-servicios/:id',
        builder: (context, state) =>
            ServiceDetailScreen(serviceId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/mis-servicios/:id/solicitudes/:requestId/presupuestos',
        builder: (context, state) => BudgetComparisonScreen(
          serviceId: state.pathParameters['id']!,
          requestId: state.pathParameters['requestId']!,
        ),
      ),
      GoRoute(
        path: '/servicios/:serviceId/solicitudes/:requestId/presupuesto',
        builder: (context, state) => BudgetBuilderScreen(
          serviceId: state.pathParameters['serviceId']!,
          requestId: state.pathParameters['requestId']!,
          categoryId: state.extra! as int,
        ),
      ),
      GoRoute(
        path: '/servicios/:serviceId/adicional',
        builder: (context, state) => AdditionalBudgetScreen(
          serviceId: state.pathParameters['serviceId']!,
          categoryId: state.extra! as int,
        ),
      ),
      GoRoute(
        path: '/contratos',
        builder: (context, state) => const MyContractsScreen(),
      ),
      GoRoute(
        path: '/contratos/:referenceId',
        builder: (context, state) => ContractPreviewScreen(
          contractReferenceId: state.pathParameters['referenceId']!,
        ),
      ),
      GoRoute(
        path: '/mis-calificaciones',
        builder: (context, state) => const MyRatingStatsScreen(),
      ),
      GoRoute(
        path: '/profesional',
        builder: (context, state) => const ProfessionalHomeScreen(),
      ),
      GoRoute(
        path: '/profesional/onboarding',
        builder: (context, state) => const ProfessionalOnboardingScreen(),
      ),
      GoRoute(
        path: '/profesional/mis-servicios',
        builder: (context, state) => const ProfessionalServicesScreen(),
      ),
      GoRoute(
        path: '/profesional/mis-documentos',
        builder: (context, state) => const MyDocumentsScreen(),
      ),
      GoRoute(
        path: '/profesional/mi-portafolio',
        builder: (context, state) => const MyPortfolioScreen(),
      ),
      GoRoute(
        path: '/profesional/mis-calificaciones',
        builder: (context, state) => const ProfessionalRatingStatsScreen(),
      ),
      GoRoute(
        path: '/pagos/metodos',
        builder: (context, state) => const PaymentMethodsScreen(),
      ),
      GoRoute(
        path: '/pagos/metodos/nuevo',
        builder: (context, state) => const AddPaymentMethodScreen(),
      ),
      GoRoute(
        path: '/pagos/historial',
        builder: (context, state) => const PaymentHistoryScreen(),
      ),
      GoRoute(
        path: '/pagos/historial/:id',
        builder: (context, state) =>
            PaymentDetailScreen(paymentId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/pagos/pagar/:serviceId',
        builder: (context, state) =>
            PayServiceScreen(serviceId: state.pathParameters['serviceId']!),
      ),
    ],
  );
});

class TekoApp extends ConsumerWidget {
  const TekoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final locale = ref.watch(localeControllerProvider).valueOrNull;

    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      locale: locale,
      routerConfig: router,
      scaffoldMessengerKey: pushNotificationScaffoldMessengerKey,
      builder: (context, child) => ConsentGateway(
        child: PushNotificationGateway(
          child: UpdateCheckGateway(child: child!),
        ),
      ),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
