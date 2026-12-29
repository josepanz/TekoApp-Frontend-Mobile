# Informe de ejecución QA — unit — e2e-w4-ratings-tracking-cumplimiento

| Campo | Valor |
|---|---|
| Fecha y hora | 2026-12-18 18:06 |
| Repo | TekoApp-Frontend-Mobile |
| Rama | `test/e2e-w4-ratings-tracking-cumplimiento` |
| Commit | `b816614` (base de la ejecución) |
| Entorno | local (windows), flutter test sobre VM; Dio mockeado; Flutter 3.44.8 |
| Comando | `flutter test --machine --coverage` |
| Ejecutor | ejecución local automatizada |

> Tablas generadas por `tool/qa_report.dart` desde la salida JSON
> de `flutter test --machine`. Las secciones 3, 4 y 6 se completan a mano.

## 1. Resumen

| Total | Pasaron | Fallaron | Omitidos | Duración | Cobertura |
|---:|---:|---:|---:|---:|---|
| 701 | 701 | 0 | 0 | 276.2s | 6126 / 7801 líneas = 78.5 % |

Resultado global del runner: success.

## 2. Resultados por área / feature

| Área / feature | Archivos | Casos | Pasaron | Fallaron | Omitidos | Estado |
|---|---:|---:|---:|---:|---:|---|
| `test` | 2 | 8 | 8 | 0 | 0 | OK |
| `test/core/api_client` | 5 | 20 | 20 | 0 | 0 | OK |
| `test/core/auth` | 7 | 32 | 32 | 0 | 0 | OK |
| `test/core/locale` | 1 | 3 | 3 | 0 | 0 | OK |
| `test/core/location` | 1 | 1 | 1 | 0 | 0 | OK |
| `test/core/realtime` | 1 | 12 | 12 | 0 | 0 | OK |
| `test/core/theme` | 1 | 5 | 5 | 0 | 0 | OK |
| `test/core/update` | 3 | 14 | 14 | 0 | 0 | OK |
| `test/design_system` | 1 | 5 | 5 | 0 | 0 | OK |
| `test/e2e` | 1 | 1 | 1 | 0 | 0 | OK |
| `test/features/account_deletion` | 5 | 20 | 20 | 0 | 0 | OK |
| `test/features/ai_disclosures` | 1 | 6 | 6 | 0 | 0 | OK |
| `test/features/auth` | 6 | 48 | 48 | 0 | 0 | OK |
| `test/features/budgets` | 5 | 14 | 14 | 0 | 0 | OK |
| `test/features/categories` | 3 | 8 | 8 | 0 | 0 | OK |
| `test/features/contracts` | 6 | 22 | 22 | 0 | 0 | OK |
| `test/features/home` | 1 | 10 | 10 | 0 | 0 | OK |
| `test/features/legal_consents` | 7 | 28 | 28 | 0 | 0 | OK |
| `test/features/locations` | 7 | 29 | 29 | 0 | 0 | OK |
| `test/features/notifications` | 3 | 14 | 14 | 0 | 0 | OK |
| `test/features/payments` | 13 | 95 | 95 | 0 | 0 | OK |
| `test/features/professional_documents` | 5 | 16 | 16 | 0 | 0 | OK |
| `test/features/professional_portfolio` | 3 | 10 | 10 | 0 | 0 | OK |
| `test/features/professional_profile` | 4 | 14 | 14 | 0 | 0 | OK |
| `test/features/profile` | 4 | 21 | 21 | 0 | 0 | OK |
| `test/features/promotions` | 2 | 8 | 8 | 0 | 0 | OK |
| `test/features/ratings` | 5 | 22 | 22 | 0 | 0 | OK |
| `test/features/service_progress` | 4 | 23 | 23 | 0 | 0 | OK |
| `test/features/services` | 16 | 68 | 68 | 0 | 0 | OK |
| `test/shared/widgets` | 14 | 53 | 53 | 0 | 0 | OK |
| `test/tool` | 1 | 4 | 4 | 0 | 0 | OK |
| `test/tool/openapi_codegen` | 4 | 67 | 67 | 0 | 0 | OK |

### Inventario por archivo de test

| Archivo | Casos | Pasaron | Fallaron | Omitidos | Estado |
|---|---:|---:|---:|---:|---|
| `test/app_redirect_test.dart` | 7 | 7 | 0 | 0 | OK |
| `test/app_test.dart` | 1 | 1 | 0 | 0 | OK |
| `test/core/api_client/backend_error_message_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/core/api_client/consent_required_interceptor_test.dart` | 7 | 7 | 0 | 0 | OK |
| `test/core/api_client/envelope_interceptor_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/core/api_client/network_smoke_check_provider_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/core/api_client/retry_on_transient_error_interceptor_test.dart` | 5 | 5 | 0 | 0 | OK |
| `test/core/auth/bearer_auth_interceptor_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/core/auth/biometric_login_service_test.dart` | 7 | 7 | 0 | 0 | OK |
| `test/core/auth/refresh_token_interceptor_test.dart` | 6 | 6 | 0 | 0 | OK |
| `test/core/auth/rsa_encryptor_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/core/auth/secure_cookie_storage_test.dart` | 5 | 5 | 0 | 0 | OK |
| `test/core/auth/session_provider_test.dart` | 5 | 5 | 0 | 0 | OK |
| `test/core/auth/user_summary_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/core/locale/locale_provider_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/core/location/current_location_provider_test.dart` | 1 | 1 | 0 | 0 | OK |
| `test/core/realtime/locations_socket_service_test.dart` | 12 | 12 | 0 | 0 | OK |
| `test/core/theme/app_theme_test.dart` | 5 | 5 | 0 | 0 | OK |
| `test/core/update/environment_release_matcher_test.dart` | 6 | 6 | 0 | 0 | OK |
| `test/core/update/update_available_dialog_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/core/update/update_check_repository_test.dart` | 5 | 5 | 0 | 0 | OK |
| `test/design_system/tokens_generated_test.dart` | 5 | 5 | 0 | 0 | OK |
| `test/e2e/login_profile_logout_test.dart` | 1 | 1 | 0 | 0 | OK |
| `test/features/account_deletion/data/account_deletion_repository_test.dart` | 6 | 6 | 0 | 0 | OK |
| `test/features/account_deletion/providers/cancel_deletion_controller_provider_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/account_deletion/providers/request_deletion_controller_provider_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/account_deletion/widgets/account_deletion_banner_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/features/account_deletion/widgets/account_deletion_screen_test.dart` | 6 | 6 | 0 | 0 | OK |
| `test/features/ai_disclosures/data/ai_disclosures_repository_test.dart` | 6 | 6 | 0 | 0 | OK |
| `test/features/auth/data/auth_repository_test.dart` | 21 | 21 | 0 | 0 | OK |
| `test/features/auth/providers/biometric_login_controller_provider_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/features/auth/providers/biometric_opt_in_controller_provider_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/features/auth/providers/login_controller_provider_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/features/auth/widgets/login_screen_test.dart` | 13 | 13 | 0 | 0 | OK |
| `test/features/auth/widgets/register_screen_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/features/budgets/data/budgets_repository_test.dart` | 6 | 6 | 0 | 0 | OK |
| `test/features/budgets/providers/select_budget_option_controller_provider_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/budgets/providers/submit_budget_options_controller_provider_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/budgets/widgets/budget_builder_screen_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/budgets/widgets/budget_comparison_screen_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/categories/data/categories_repository_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/features/categories/models/category_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/features/categories/providers/categories_provider_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/contracts/data/contracts_repository_test.dart` | 6 | 6 | 0 | 0 | OK |
| `test/features/contracts/models/contract_test.dart` | 6 | 6 | 0 | 0 | OK |
| `test/features/contracts/providers/generate_contract_controller_provider_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/contracts/providers/sign_contract_controller_provider_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/contracts/widgets/contract_preview_screen_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/features/contracts/widgets/my_contracts_screen_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/home/widgets/home_screen_test.dart` | 10 | 10 | 0 | 0 | OK |
| `test/features/legal_consents/data/legal_consents_repository_test.dart` | 7 | 7 | 0 | 0 | OK |
| `test/features/legal_consents/models/ai_disclosure_entity_type_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/legal_consents/models/legal_document_type_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/legal_consents/providers/consent_required_bridge_provider_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/features/legal_consents/providers/legal_consents_controller_provider_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/features/legal_consents/widgets/legal_consent_screen_test.dart` | 7 | 7 | 0 | 0 | OK |
| `test/features/legal_consents/widgets/privacy_and_data_screen_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/features/locations/data/locations_repository_test.dart` | 7 | 7 | 0 | 0 | OK |
| `test/features/locations/models/nearby_professional_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/features/locations/models/professional_last_location_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/locations/providers/assigned_professional_location_provider_test.dart` | 9 | 9 | 0 | 0 | OK |
| `test/features/locations/providers/nearby_professionals_provider_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/features/locations/providers/online_status_controller_provider_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/features/locations/widgets/nearby_professionals_map_screen_test.dart` | 1 | 1 | 0 | 0 | OK |
| `test/features/notifications/data/notifications_repository_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/features/notifications/models/push_notification_payload_test.dart` | 6 | 6 | 0 | 0 | OK |
| `test/features/notifications/providers/push_registration_controller_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/features/payments/data/payments_repository_test.dart` | 28 | 28 | 0 | 0 | OK |
| `test/features/payments/models/payable_base_amount_test.dart` | 6 | 6 | 0 | 0 | OK |
| `test/features/payments/models/payment_method_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/payments/models/payment_test.dart` | 5 | 5 | 0 | 0 | OK |
| `test/features/payments/providers/payment_method_controller_provider_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/payments/providers/payment_methods_provider_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/payments/widgets/add_payment_method_screen_test.dart` | 5 | 5 | 0 | 0 | OK |
| `test/features/payments/widgets/pay_service_screen_test.dart` | 13 | 13 | 0 | 0 | OK |
| `test/features/payments/widgets/payment_detail_screen_test.dart` | 8 | 8 | 0 | 0 | OK |
| `test/features/payments/widgets/payment_history_screen_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/features/payments/widgets/payment_methods_screen_test.dart` | 8 | 8 | 0 | 0 | OK |
| `test/features/payments/widgets/payment_retry_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/features/payments/widgets/tip_dialog_test.dart` | 8 | 8 | 0 | 0 | OK |
| `test/features/professional_documents/data/professional_documents_repository_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/features/professional_documents/models/professional_document_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/features/professional_documents/providers/upload_document_controller_provider_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/professional_documents/widgets/my_documents_screen_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/features/professional_documents/widgets/professional_documents_section_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/professional_portfolio/data/professional_portfolio_repository_test.dart` | 5 | 5 | 0 | 0 | OK |
| `test/features/professional_portfolio/providers/upload_portfolio_item_controller_provider_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/professional_portfolio/widgets/my_portfolio_screen_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/features/professional_profile/data/professional_profile_repository_test.dart` | 5 | 5 | 0 | 0 | OK |
| `test/features/professional_profile/providers/professional_onboarding_controller_provider_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/professional_profile/widgets/professional_home_screen_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/features/professional_profile/widgets/professional_onboarding_screen_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/features/profile/data/profile_repository_test.dart` | 8 | 8 | 0 | 0 | OK |
| `test/features/profile/providers/update_profile_controller_provider_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/profile/providers/upload_avatar_controller_provider_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/profile/widgets/profile_screen_test.dart` | 9 | 9 | 0 | 0 | OK |
| `test/features/promotions/data/promotions_repository_test.dart` | 5 | 5 | 0 | 0 | OK |
| `test/features/promotions/models/promotion_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/features/ratings/data/ratings_error_matrix_test.dart` | 6 | 6 | 0 | 0 | OK |
| `test/features/ratings/data/ratings_repository_test.dart` | 7 | 7 | 0 | 0 | OK |
| `test/features/ratings/models/rating_test.dart` | 5 | 5 | 0 | 0 | OK |
| `test/features/ratings/widgets/my_rating_stats_screen_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/ratings/widgets/professional_rating_stats_screen_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/service_progress/data/service_progress_repository_test.dart` | 7 | 7 | 0 | 0 | OK |
| `test/features/service_progress/providers/service_progress_controller_provider_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/features/service_progress/widgets/add_progress_entry_sheet_test.dart` | 7 | 7 | 0 | 0 | OK |
| `test/features/service_progress/widgets/progress_timeline_test.dart` | 5 | 5 | 0 | 0 | OK |
| `test/features/services/data/services_repository_test.dart` | 18 | 18 | 0 | 0 | OK |
| `test/features/services/models/service_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/features/services/providers/available_services_provider_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/services/providers/my_client_services_provider_test.dart` | 1 | 1 | 0 | 0 | OK |
| `test/features/services/providers/my_professional_services_provider_test.dart` | 1 | 1 | 0 | 0 | OK |
| `test/features/services/providers/propose_on_service_controller_provider_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/services/providers/request_service_controller_provider_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/features/services/providers/respond_to_request_controller_provider_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/services/providers/service_detail_provider_test.dart` | 1 | 1 | 0 | 0 | OK |
| `test/features/services/providers/service_requests_provider_test.dart` | 1 | 1 | 0 | 0 | OK |
| `test/features/services/providers/service_transition_controller_provider_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/features/services/widgets/available_services_screen_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/features/services/widgets/my_services_screen_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/features/services/widgets/professional_services_screen_test.dart` | 6 | 6 | 0 | 0 | OK |
| `test/features/services/widgets/request_service_screen_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/features/services/widgets/service_detail_screen_test.dart` | 15 | 15 | 0 | 0 | OK |
| `test/shared/widgets/ai_disclosure_badge_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/shared/widgets/async_state_view_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/shared/widgets/resolved_network_image_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/shared/widgets/teko_avatar_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/shared/widgets/teko_badge_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/shared/widgets/teko_button_test.dart` | 6 | 6 | 0 | 0 | OK |
| `test/shared/widgets/teko_card_test.dart` | 2 | 2 | 0 | 0 | OK |
| `test/shared/widgets/teko_empty_state_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/shared/widgets/teko_gradient_background_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/shared/widgets/teko_input_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/shared/widgets/teko_password_field_test.dart` | 3 | 3 | 0 | 0 | OK |
| `test/shared/widgets/teko_semantics_test.dart` | 4 | 4 | 0 | 0 | OK |
| `test/shared/widgets/teko_skeleton_test.dart` | 6 | 6 | 0 | 0 | OK |
| `test/shared/widgets/teko_toast_test.dart` | 7 | 7 | 0 | 0 | OK |
| `test/tool/openapi_codegen/dart_enum_parser_test.dart` | 8 | 8 | 0 | 0 | OK |
| `test/tool/openapi_codegen/dart_model_parser_test.dart` | 9 | 9 | 0 | 0 | OK |
| `test/tool/openapi_codegen/drift_checker_test.dart` | 28 | 28 | 0 | 0 | OK |
| `test/tool/openapi_codegen/model_generator_test.dart` | 22 | 22 | 0 | 0 | OK |
| `test/tool/qa_junit_test.dart` | 4 | 4 | 0 | 0 | OK |

### Casos fallidos

Ninguno.

### Casos omitidos

Ninguno.

### Cobertura por directorio de `lib/`

| Directorio | Líneas cubiertas | Instrumentadas | % |
|---|---:|---:|---:|
| `lib/app.dart` | 59 | 89 | 66.3 |
| `lib/core/api_client` | 83 | 94 | 88.3 |
| `lib/core/auth` | 115 | 132 | 87.1 |
| `lib/core/config` | 0 | 4 | 0.0 |
| `lib/core/locale` | 11 | 11 | 100.0 |
| `lib/core/location` | 6 | 25 | 24.0 |
| `lib/core/mode` | 1 | 1 | 100.0 |
| `lib/core/realtime` | 70 | 99 | 70.7 |
| `lib/core/theme` | 44 | 50 | 88.0 |
| `lib/core/update` | 110 | 145 | 75.9 |
| `lib/design_system` | 1 | 2 | 50.0 |
| `lib/features/account_deletion` | 185 | 195 | 94.9 |
| `lib/features/ai_disclosures` | 56 | 60 | 93.3 |
| `lib/features/auth` | 357 | 398 | 89.7 |
| `lib/features/budgets` | 312 | 399 | 78.2 |
| `lib/features/categories` | 44 | 49 | 89.8 |
| `lib/features/contracts` | 284 | 325 | 87.4 |
| `lib/features/home` | 112 | 117 | 95.7 |
| `lib/features/legal_consents` | 290 | 351 | 82.6 |
| `lib/features/locations` | 221 | 224 | 98.7 |
| `lib/features/notifications` | 93 | 136 | 68.4 |
| `lib/features/payments` | 845 | 930 | 90.9 |
| `lib/features/professional_documents` | 217 | 363 | 59.8 |
| `lib/features/professional_portfolio` | 156 | 315 | 49.5 |
| `lib/features/professional_profile` | 244 | 276 | 88.4 |
| `lib/features/profile` | 218 | 263 | 82.9 |
| `lib/features/promotions` | 73 | 79 | 92.4 |
| `lib/features/ratings` | 245 | 264 | 92.8 |
| `lib/features/service_progress` | 194 | 283 | 68.6 |
| `lib/features/services` | 720 | 796 | 90.5 |
| `lib/l10n` | 456 | 1007 | 45.3 |
| `lib/shared/widgets` | 304 | 319 | 95.3 |

## 3. Defectos encontrados

| ID | Severidad | Caso | Descripción y repro | Estado |
|---|---|---|---|---|
| DEF-MOB-001 | Alta | CP-MOB-PAY-022/023 | El cupón se calculaba sobre `finalAmount ?? totalAmount`; el servidor usa `finalAmount` → oferta aceptada → `fixedPrice` → `totalAmount`. Con un servicio sin `finalAmount` y con oferta aceptada, validar/aplicar el cupón mandaba otro `serviceAmount` y el pago terminaba en `PAYMENT_PROMOTION_NOT_APPLICABLE` o `PAYMENT_AMOUNT_MISMATCH`. | Corregido (`4166703`) |
| DEF-MOB-002 | Media | CP-MOB-ERR-001, CP-MOB-RAT-001/013 | Un 400 de validación llega con `message` genérico ("Múltiples errores de validación") y el detalle por campo en `error.errors`; los repositorios de ratings, pagos/propinas, bitácora, consentimientos y disclosures lo ignoraban y mostraban el genérico. Repro: POST /ratings o /payments/:id/tip con un campo inválido. | Corregido (`f770cf8`) vía `extractBackendMessage`. Quedan sin migrar los repositorios de budgets, contracts, professional_documents y professional_portfolio (fuera del alcance M7-M9) |
| DEF-MOB-003 | Media | CP-MOB-RAT-015/016 | Si `GET /tips/config` fallaba (sin red, 403, 404, 5xx), la excepción salía sin manejar del botón "Dejar propina" y el usuario no veía nada. | Corregido (`acffae6`) |
| DEF-MOB-004 | Alta | CP-MOB-CUM-020..022 | `LegalConsentScreen` no mostraba nada si `POST /legal/consents` fallaba (el texto `legalConsentAcceptError` existía pero nunca se usaba): el botón dejaba de cargar y el usuario no sabía si había aceptado. Es la pantalla que bloquea la operación cuando falta consentimiento. | Corregido (`ca2a657`) |
| DEF-MOB-005 | Baja | CP-MOB-TRK-001 | Si el backend rechaza la suscripción exacta, el mapa del servicio cae al canal global aproximado y mostraba esa posición como si fuera exacta. | Corregido (`db4b249`): aviso "Ubicación aproximada" |
| DEF-MOB-006 | Media | CP-MOB-RAT-030 | Mobile no tiene UI de disputas de pago (el backend expone `POST/GET /payments/:id/disputes` y `.../withdraw`): no hay pantalla, repositorio ni modelo. Por eso el flujo "abrir disputa" quedó bloqueado en `.maestro/pendientes/`. | ABIERTO: es una feature nueva (alcance y reglas de disputa), requiere decisión de José |
| DEF-MOB-007 | Baja | (sin caso) | `TipConfig.isEnabled` e `isMandatory` se parsean pero no se usan: el botón "Dejar propina" aparece aunque las propinas estén deshabilitadas (el backend lo rechaza con `TIPS_DISABLED` y el mensaje se muestra) y no se trata la propina obligatoria. | ABIERTO: ocultar el botón o tratar `isMandatory` es una decisión de negocio |
| DEF-MOB-008 | Alta | (sin caso) | Tras DEF-BE-070 el backend responde 429 `ACCOUNT_TEMPORARILY_LOCKED` (con `retryAfter`/`lockedUntil` y header `Retry-After`) a partir del 4.º fallo; `_classifyLogin` solo conocía el 401, así que el 429 se mostraba como "servicio no disponible". Además el bloqueo administrativo (401 `USER_BLOCKED`) se mostraba como credenciales inválidas. | Corregido: `AccountLockedFailure` (minutos redondeados hacia arriba, aviso de revisar el correo) y `AccountBlockedFailure`, textos es/en, también en login biométrico; +8 tests (5 del clasificador, 3 de pantalla). Nota: hoy el backend no envía `errorCode` en el 401 de usuario bloqueado (solo `message`), así que `AccountBlockedFailure` se activará cuando lo agregue |

Posterior al cierre (2026-12-20): DEF-MOB-008 corregido; `flutter test` 709/709, `flutter analyze --fatal-infos` y `dart format` limpios.

Hallazgo conocido que NO se toca: `USER_CONTENT_LIABILITY` no se exige en el backend; su corrección espera la decisión del equipo legal.


## 4. Desvíos y observaciones

- Total de tests: 701 (W3: 663; +38 netos en W4). Tres corridas consecutivas de `flutter test` en verde: corrida 1 (`--machine --coverage`, base de las tablas) 701/701 en 276.2 s; corrida 2 701/701; corrida 3 701/701. Sin flakies ni omitidos.
- `flutter analyze --fatal-infos`: sin issues. `dart format --set-exit-if-changed lib test`: limpio. Flutter local 3.44.8, igual que el pin de CI; sin deprecaciones nuevas.
- Los tests de `service_detail_screen_test.dart` con mapa imprimen `ClientException` de los tiles de OpenStreetMap (los widgets de test no tienen red real); preexistente, no falla ningún caso.
- Flujos Maestro W4 **escritos, sin ejecutar**: no hay emulador ni dispositivo, y tampoco Java en este equipo, así que ni siquiera se pudo correr `maestro check-syntax`. Archivos: `m7-calificar-propina`, `m7-propina-libre`, `m8-tracking-profesional-emite`, `m8-tracking-cliente-ve`, `m9-consentimiento-aceptar`, `m9-consentimiento-revocar`, `m9-eliminar-cuenta` (agregados al `flowsOrder` de `config.yaml`) y `pendientes/m7-abrir-disputa` (bloqueado por DEF-MOB-006, con ids tentativos). Los flujos M7/M8 requieren datos que el seed base no crea (servicio COMPLETED con pago, servicio IN_PROGRESS asignado): hay que crearlos con el helper e2e del backend. El mock de GPS (`adb emu geo fix <lon> <lat>`) está documentado en `m8-tracking-profesional-emite.yaml`. El de aceptar consentimiento depende del selector de archivos del emulador.
- Ids nuevos de selectores (13) documentados en `docs/e2e-selectors.md`.
- La bitácora con foto exige consentimiento: la regla la resuelve el interceptor de 403 `CONSENT_REQUIRED` (`consent_required_interceptor_test.dart`, 7 casos previos); no se agregó un flujo Maestro con foto porque depende del selector de imágenes del sistema.
- Matriz de errores: 401 la resuelve el interceptor de refresh (`refresh_token_interceptor_test.dart`); 403 de pantalla, 404, 409 explicado, 400 con detalle por campo y sin red se cubren por feature (ver `CP-RAT.md` y `CP-CUM.md`).


## 5. Evidencia

- Salida cruda: `build/qa/w4_run1.jsonl`, `build/qa/w4_run2.txt`, `build/qa/w4_run3.txt` (no se commitean).
- Cobertura: `coverage/lcov.info` (no se commitea).

## 6. Veredicto

**APROBADO CON OBSERVACIONES.** Criterio: 701/701 en tres corridas consecutivas, análisis y formato limpios y todos los defectos corregibles (DEF-MOB-001..005) corregidos con test de regresión. Las observaciones son DEF-MOB-006 y DEF-MOB-007 (abiertos, esperan decisión de José) y que los flujos Maestro no se ejecutaron. Es un informe de tests unitarios y de widget, no de e2e real: no tiene sección de logs de servicios.
