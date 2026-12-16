import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens official storefronts in the platform's secure default browser.
/// This keeps the same store flow available on mobile, desktop and web.
class StoreWebView extends StatelessWidget {
  final String url;
  const StoreWebView({super.key, required this.url});

  Future<void> _openStore(BuildContext context) async {
    final uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('رابط المتجر غير صالح.')),
      );
      return;
    }
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح المتجر الرسمي.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.storefront_rounded, size: 56),
          const SizedBox(height: 12),
          const Text(
            'سيتم فتح المتجر الرسمي في المتصفح الآمن لجهازك.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => _openStore(context),
            icon: const Icon(Icons.open_in_new),
            label: const Text('فتح المتجر الرسمي'),
          ),
        ],
      ),
    ),
  );
}
