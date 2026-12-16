import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class StoreWebView extends StatelessWidget {
  final String url;
  const StoreWebView({super.key, required this.url});

  @override
  Widget build(BuildContext context) {
    if (Platform.isAndroid) {
      return AndroidView(
        viewType: 'com.nova.games/store-webview',
        creationParams: {'url': url},
        creationParamsCodec: const StandardMessageCodec(),
      );
    }
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.open_in_browser, size: 48),
        const SizedBox(height: 12),
        const Text('بوابة المتجر داخل التطبيق متاحة على Android حالياً.'),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
          icon: const Icon(Icons.open_in_new),
          label: const Text('فتح المتجر الرسمي'),
        ),
      ]),
    );
  }
}
