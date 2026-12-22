import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/tokens/kadak_tokens.dart';
import '../../shared/providers/app_providers.dart';

/// Miku Browser — asal WebView, secure defaults.
/// SSL error ignore nahi hota, JavaScript bridge expose nahi hai.
class BrowserScreen extends ConsumerStatefulWidget {
  const BrowserScreen({super.key});

  @override
  ConsumerState<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends ConsumerState<BrowserScreen> {
  final _addressController = TextEditingController();
  InAppWebViewController? _controller;
  double _progress = 0;

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _go(String input) async {
    final value = input.trim();
    if (value.isEmpty) return;
    final isUrl = value.contains('.') && !value.contains(' ');
    final url = isUrl
        ? (value.startsWith('http') ? value : 'https://$value')
        : 'https://duckduckgo.com/?q=${Uri.encodeQueryComponent(value)}';
    await _controller?.loadUrl(urlRequest: URLRequest(url: WebUri(url)));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ref.watch(themeProvider);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                KadakSpacing.lg,
                KadakSpacing.md,
                KadakSpacing.lg,
                KadakSpacing.sm,
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => _controller?.goBack(),
                  ),
                  IconButton(
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: () => _controller?.goForward(),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _addressController,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.go,
                      onSubmitted: _go,
                      decoration: const InputDecoration(
                        hintText: 'Search ya website likho',
                        isDense: true,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: () => _controller?.reload(),
                  ),
                ],
              ),
            ),
            if (_progress < 1)
              LinearProgressIndicator(
                value: _progress == 0 ? null : _progress,
                color: tokens.accent,
                backgroundColor: tokens.surface,
              ),
            Expanded(
              child: InAppWebView(
                initialUrlRequest: URLRequest(
                  url: WebUri('https://duckduckgo.com/'),
                ),
                initialSettings: InAppWebViewSettings(
                  javaScriptEnabled: true,
                  allowFileAccess: false,
                  allowContentAccess: false,
                ),
                onWebViewCreated: (c) => _controller = c,
                onProgressChanged: (_, progress) =>
                    setState(() => _progress = progress / 100),
                onUpdateVisitedHistory: (_, url, __) {
                  if (url != null) _addressController.text = url.toString();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
