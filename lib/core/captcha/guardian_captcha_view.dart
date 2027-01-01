import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'captcha_page.dart';
import 'captcha_view.dart';

/// Widget de captcha de guardian (`/captcha/v1/api.js`) en un WebView. La página se carga como
/// HTML local con `baseUrl` en [host], que es el origen que guardian valida contra el sitio; no se
/// pide nada a ese servidor.
class GuardianCaptchaView extends StatefulWidget {
  const GuardianCaptchaView({
    super.key,
    required this.request,
    required this.host,
    required this.onToken,
    required this.onUnavailable,
  });

  final CaptchaViewRequest request;
  final String host;
  final ValueChanged<String> onToken;
  final VoidCallback onUnavailable;

  @override
  State<GuardianCaptchaView> createState() => _GuardianCaptchaViewState();
}

class _GuardianCaptchaViewState extends State<GuardianCaptchaView> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    final baseUrl = 'https://${widget.host}/';
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..addJavaScriptChannel(captchaChannelName, onMessageReceived: _onMessage)
      ..setNavigationDelegate(
        NavigationDelegate(
          // Los iframes (guardian y su proveedor) cargan libres; la página principal no navega.
          onNavigationRequest: (request) => !request.isMainFrame ||
                  request.url == baseUrl ||
                  request.url == 'about:blank' ||
                  request.url.startsWith('data:')
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
        ),
      )
      ..loadHtmlString(buildCaptchaPage(widget.request), baseUrl: baseUrl);
  }

  void _onMessage(JavaScriptMessage message) {
    if (!mounted) return;
    switch (CaptchaPageMessage.parse(message.message)) {
      case CaptchaPageToken(:final token):
        widget.onToken(token);
      case CaptchaPageUnavailable():
        widget.onUnavailable();
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: _controller);
}
