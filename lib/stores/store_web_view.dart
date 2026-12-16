import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter_windows/webview_flutter_windows.dart';

class StoreWebView extends StatefulWidget {
  final String url;
  const StoreWebView({super.key, required this.url});

  @override
  State<StoreWebView> createState() => _StoreWebViewState();
}

class _StoreWebViewState extends State<StoreWebView> {
  final WebviewController _windowsController = WebviewController();
  bool _ready = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (Platform.isWindows) _initWindowsWebView();
  }

  Future<void> _initWindowsWebView() async {
    try {
      await _windowsController.initialize();
      await _windowsController.setPopupWindowPolicy(WebviewPopupWindowPolicy.deny);
      await _windowsController.setDefaultContextMenusEnabled(true);
      await _windowsController.loadUrl(widget.url);
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      if (mounted) setState(() => _error = 'تعذر تشغيل WebView2. تأكد من توفر Microsoft Edge WebView2 Runtime. $e');
    }
  }

  @override
  void dispose() {
    if (Platform.isWindows) _windowsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (Platform.isAndroid) {
      return AndroidView(
        viewType: 'com.nova.games/store-webview',
        creationParams: {'url': widget.url},
        creationParamsCodec: const StandardMessageCodec(),
      );
    }
    if (Platform.isWindows) {
      if (_error != null) {
        return Center(child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => launchUrl(Uri.parse(widget.url), mode: LaunchMode.externalApplication),
              child: const Text('فتح المتجر في المتصفح'),
            ),
          ]),
        ));
      }
      return _ready ? Webview(_windowsController) : const Center(child: CircularProgressIndicator());
    }
    return Center(child: FilledButton(
      onPressed: () => launchUrl(Uri.parse(widget.url), mode: LaunchMode.externalApplication),
      child: const Text('فتح المتجر الرسمي'),
    ));
  }
}
