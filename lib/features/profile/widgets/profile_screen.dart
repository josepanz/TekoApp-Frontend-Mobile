import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/auth/session_provider.dart';
import '../../../core/auth/session_state.dart';
import '../../../core/auth/user_summary.dart';
import '../../../core/locale/locale_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/teko_avatar.dart';
import '../../../shared/widgets/teko_button.dart';
import '../../../shared/widgets/teko_input.dart';
import '../../auth/providers/biometric_opt_in_controller_provider.dart';
import '../models/profile_failure.dart';
import '../providers/share_contact_info_controller_provider.dart';
import '../providers/update_profile_controller_provider.dart';
import '../providers/upload_avatar_controller_provider.dart';

/// "Mi perfil": ver + editar nombre/apellido/teléfono y avatar (ver
/// `openspec/changes/0002-auth-and-design-system.md`). El logout ya era real desde el Paso 5 de
/// la Fase 0002.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

/// `null` = seguir el idioma del sistema operativo (ver `core/locale/locale_provider.dart`).
class _LanguageSelector extends ConsumerWidget {
  const _LanguageSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final locale = ref.watch(localeControllerProvider).valueOrNull;

    return Row(
      children: [
        Expanded(child: Text(l10n.profileLanguageLabel)),
        Semantics(
          identifier: 'profile.profile.language_selector',
          child: DropdownButton<String?>(
            key: const Key('profile_language_selector'),
            value: locale?.languageCode,
            items: [
              DropdownMenuItem(
                value: null,
                child: Text(l10n.profileLanguageSystem),
              ),
              DropdownMenuItem(
                value: 'es',
                child: Text(l10n.profileLanguageSpanish),
              ),
              DropdownMenuItem(
                value: 'en',
                child: Text(l10n.profileLanguageEnglish),
              ),
            ],
            onChanged: (code) => ref
                .read(localeControllerProvider.notifier)
                .setLocale(code == null ? null : Locale(code)),
          ),
        ),
      ],
    );
  }
}

/// Estado del opt-in de login biométrico (ver `openspec/specs/biometric-login.md`) — solo se
/// puede DESACTIVAR desde acá. Activarlo requiere la contraseña en texto plano, que esta pantalla
/// no tiene; se ofrece en su lugar como un diálogo justo después de un login exitoso
/// (`login_screen.dart`, `_handleLoginSuccess`).
class _BiometricLoginToggle extends ConsumerWidget {
  const _BiometricLoginToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final enabled =
        ref.watch(biometricOptInControllerProvider).valueOrNull ?? false;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.profileBiometricLabel),
              if (!enabled)
                Text(
                  l10n.profileBiometricHint,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
        ),
        Semantics(
          identifier: 'profile.profile.biometric_switch',
          child: Switch(
            key: const Key('profile_biometric_switch'),
            value: enabled,
            onChanged: enabled
                ? (_) => ref
                    .read(biometricOptInControllerProvider.notifier)
                    .disable()
                : null,
          ),
        ),
      ],
    );
  }
}

/// Checkbox "compartir mi contacto" (ver `share_contact_info_controller_provider.dart`) — se
/// guarda al toque, mismo patrón que `_BiometricLoginToggle` en esta misma pantalla (no forma
/// parte del formulario de nombre/apellido/teléfono, que se guarda recién con el botón
/// "Guardar").
class _ShareContactInfoToggle extends ConsumerWidget {
  const _ShareContactInfoToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(shareContactInfoControllerProvider);
    final shares = state.valueOrNull ?? true;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          identifier: 'profile.profile.share_contact_checkbox',
          child: Checkbox(
            key: const Key('profile_share_contact_info_checkbox'),
            value: shares,
            onChanged: state.isLoading
                ? null
                : (value) => ref
                    .read(shareContactInfoControllerProvider.notifier)
                    .setSharesContactInfo(value ?? true),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.profileShareContactInfoLabel),
              Text(
                l10n.profileShareContactInfoHint,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (state.hasError) ...[
                const SizedBox(height: 4),
                Text(
                  l10n.profileShareContactInfoError,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _phoneController;
  UserSummary? _initializedFor;
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController();
    _lastNameController = TextEditingController();
    _phoneController = TextEditingController();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  /// El logout espera la revocación en el backend; el botón queda en carga para no repetirlo.
  Future<void> _logout() async {
    setState(() => _isLoggingOut = true);
    await ref.read(sessionProvider.notifier).logout();
    if (mounted) setState(() => _isLoggingOut = false);
  }

  /// Los controllers se completan una sola vez por usuario logueado — si el usuario ya empezó a
  /// editar, un refresh de sesión (ej. tras guardar) no debe pisarle lo que está escribiendo.
  void _ensureControllersInitialized(UserSummary user) {
    if (_initializedFor?.referenceId == user.referenceId) return;
    _initializedFor = user;
    _firstNameController.text = user.firstName;
    _lastNameController.text = user.lastName;
    _phoneController.text = user.phoneNumber ?? '';
  }

  Future<void> _pickAndUploadAvatar() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
    );
    if (picked == null || !mounted) return;

    final bytes = await picked.readAsBytes();
    if (!mounted) return;

    await ref.read(uploadAvatarControllerProvider.notifier).submit(
          bytes: bytes,
          filename: picked.name,
          mimeType: _mimeTypeFor(picked.name),
        );
  }

  String _mimeTypeFor(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    return 'image/jpeg';
  }

  void _submit(UserSummary user) {
    if (_formKey.currentState?.validate() != true) return;
    ref.read(updateProfileControllerProvider.notifier).submit(
          firstName: _firstNameController.text.trim(),
          lastName: _lastNameController.text.trim(),
          phoneNumber: _phoneController.text.trim(),
        );
  }

  String _updateErrorMessage(AppLocalizations l10n, Object? error) {
    return switch (error) {
      ProfileValidationFailure() => l10n.profileErrorValidation,
      _ => l10n.profileErrorServiceUnavailable,
    };
  }

  String _avatarErrorMessage(AppLocalizations l10n, Object? error) {
    return switch (error) {
      AvatarTooLargeFailure() => l10n.avatarErrorTooLarge,
      AvatarUnsupportedTypeFailure() => l10n.avatarErrorUnsupportedType,
      _ => l10n.avatarErrorUpload,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final session = ref.watch(sessionProvider);
    final updateState = ref.watch(updateProfileControllerProvider);
    final avatarState = ref.watch(uploadAvatarControllerProvider);

    if (session is SessionServiceUnavailable) {
      // 5xx/sin conexión NUNCA implica "no hay sesión" (ver specs/auth-and-session.md) — el
      // guard de go_router deliberadamente no redirige a login acá, así que esta pantalla tiene
      // que mostrar algo estable en vez de un spinner infinito (pumpAndSettle jamás converge con
      // un CircularProgressIndicator eterno — se detectó escribiendo el test, no en producción).
      return Scaffold(
        appBar: AppBar(title: Text(l10n.profileTitle)),
        body: Center(child: Text(l10n.profileServiceUnavailable)),
      );
    }

    if (session is! SessionAuthenticated) {
      // SessionUnknown (todavía resolviendo) o, defensivamente, SessionUnauthenticated (el guard
      // de go_router ya está redirigiendo a /login en este instante) — spinner transitorio.
      return Scaffold(
        appBar: AppBar(title: Text(l10n.profileTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final user = session.user;
    _ensureControllersInitialized(user);
    final isSaving = updateState.isLoading || avatarState.isLoading;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Semantics(
                  button: true,
                  label: l10n.profileChangeAvatar,
                  identifier: 'profile.profile.change_avatar_button',
                  onTap: avatarState.isLoading ? null : _pickAndUploadAvatar,
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: avatarState.isLoading ? null : _pickAndUploadAvatar,
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        TekoAvatar(
                          name: '${user.firstName} ${user.lastName}',
                          avatarUrl: user.avatarUrl,
                          size: TekoAvatarSize.lg,
                          decorative: true,
                        ),
                        if (avatarState.isLoading)
                          const Positioned.fill(
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else
                          const CircleAvatar(
                            radius: 14,
                            child: Icon(Icons.edit, size: 16),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (avatarState.hasError) ...[
                const SizedBox(height: 8),
                Text(
                  _avatarErrorMessage(l10n, avatarState.error),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 24),
              Text(user.email, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              TekoInput(
                label: l10n.profileFirstNameLabel,
                semanticsIdentifier: 'profile.profile.first_name_field',
                controller: _firstNameController,
                enabled: !isSaving,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? l10n.profileFirstNameRequired
                    : null,
              ),
              const SizedBox(height: 12),
              TekoInput(
                label: l10n.profileLastNameLabel,
                semanticsIdentifier: 'profile.profile.last_name_field',
                controller: _lastNameController,
                enabled: !isSaving,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? l10n.profileLastNameRequired
                    : null,
              ),
              const SizedBox(height: 12),
              TekoInput(
                label: l10n.profilePhoneLabel,
                semanticsIdentifier: 'profile.profile.phone_field',
                controller: _phoneController,
                enabled: !isSaving,
                keyboardType: TextInputType.phone,
              ),
              if (updateState.hasError) ...[
                const SizedBox(height: 12),
                Text(
                  _updateErrorMessage(l10n, updateState.error),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 24),
              TekoButton(
                key: const Key('profile_save_button'),
                semanticsIdentifier: 'profile.profile.save_button',
                label: l10n.profileSave,
                loading: updateState.isLoading,
                onPressed: isSaving ? null : () => _submit(user),
              ),
              const SizedBox(height: 24),
              const _LanguageSelector(),
              const SizedBox(height: 12),
              const _BiometricLoginToggle(),
              const SizedBox(height: 12),
              const _ShareContactInfoToggle(),
              const SizedBox(height: 12),
              TekoButton(
                key: const Key('profile_privacy_and_data_button'),
                semanticsIdentifier: 'profile.profile.privacy_button',
                label: l10n.profileLinkPrivacyAndData,
                variant: TekoButtonVariant.ghost,
                onPressed: () => context.push('/perfil/privacidad-y-datos'),
              ),
              const SizedBox(height: 12),
              TekoButton(
                key: const Key('profile_sessions_button'),
                semanticsIdentifier: 'profile.profile.sessions_button',
                label: l10n.profileLinkSessions,
                variant: TekoButtonVariant.ghost,
                onPressed: () => context.push('/perfil/sesiones'),
              ),
              const SizedBox(height: 12),
              TekoButton(
                key: const Key('profile_two_step_button'),
                semanticsIdentifier: 'profile.profile.two_step_button',
                label: l10n.profileLinkTwoStep,
                variant: TekoButtonVariant.ghost,
                onPressed: () => context.push('/perfil/dos-pasos'),
              ),
              const SizedBox(height: 12),
              TekoButton(
                key: const Key('profile_logout_button'),
                semanticsIdentifier: 'profile.profile.logout_button',
                label: l10n.logout,
                variant: TekoButtonVariant.outline,
                loading: _isLoggingOut,
                onPressed: _logout,
              ),
              // Separación deliberada del logout — nunca el mismo estilo/proximidad, para que no
              // se toquen por error (ver openspec/specs/account-deletion.md).
              const SizedBox(height: 32),
              const Divider(),
              const SizedBox(height: 12),
              TekoButton(
                key: const Key('profile_delete_account_button'),
                semanticsIdentifier: 'profile.profile.delete_account_button',
                label: l10n.accountDeletionButton,
                variant: TekoButtonVariant.destructive,
                onPressed: () => context.push('/perfil/eliminar-cuenta'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
