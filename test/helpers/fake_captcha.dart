// Dobles de captcha para los tests: nunca hablan con guardian ni crean un WebView.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tekoapp_mobile/core/captcha/captcha_config.dart';
import 'package:tekoapp_mobile/core/captcha/captcha_config_repository.dart';
import 'package:tekoapp_mobile/core/captcha/captcha_view.dart';

class _FakeConfigRepository implements CaptchaConfigRepository {
  _FakeConfigRepository(this.config);

  final CaptchaConfig config;

  @override
  Future<CaptchaConfig> fetch() async => config;
}

Override captchaConfigOverride([CaptchaConfig config = CaptchaConfig.off]) =>
    captchaConfigRepositoryProvider
        .overrideWithValue(_FakeConfigRepository(config));

const enforcedCaptcha = CaptchaConfig(
  mode: CaptchaMode.enforce,
  siteKey: 'sk_test',
  issuer: 'https://guardian.test',
);

const shadowCaptcha = CaptchaConfig(
  mode: CaptchaMode.shadow,
  siteKey: 'sk_test',
  issuer: 'https://guardian.test',
);

/// Vista falsa: un botón entrega un token nuevo (`token-1`, `token-2`, ...) y otro simula que el
/// widget no cargó.
class FakeCaptchaView {
  int solved = 0;
  final requests = <CaptchaViewRequest>[];

  Override get override => captchaViewBuilderProvider.overrideWithValue(
        (request, {required onToken, required onUnavailable}) {
          requests.add(request);
          return Column(
            children: [
              TextButton(
                key: const Key('fake_captcha_solve'),
                onPressed: () => onToken('token-${++solved}'),
                child: const Text('solve'),
              ),
              TextButton(
                key: const Key('fake_captcha_fail'),
                onPressed: onUnavailable,
                child: const Text('fail'),
              ),
            ],
          );
        },
      );
}
