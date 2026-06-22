// In-app "Dumb WhatsApp" — loads the WhatsApp Web UI (whatsapp-web) in a WebView.
// Ensure the backend is running and whatsapp-web is built (npm run build in whatsapp-web/).
// The backend serves the app at /whatsapp-web/ and the same origin is used for the API.

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../utils/whatsapp_api_service.dart';

class WhatsAppWebViewScreen extends StatefulWidget {
  const WhatsAppWebViewScreen({super.key});

  @override
  State<WhatsAppWebViewScreen> createState() => _WhatsAppWebViewScreenState();
}

class _WhatsAppWebViewScreenState extends State<WhatsAppWebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    final baseUrl = WhatsAppBackendService.backendBaseUrl;
    final url = '$baseUrl/whatsapp-web/';
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() { _isLoading = true; _loadError = null; });
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _isLoading = false);
          },
          onWebResourceError: (e) {
            if (mounted) setState(() {
              _isLoading = false;
              _loadError = e.description.isNotEmpty ? e.description : 'Failed to load WhatsApp Web';
            });
          },
        ),
      )
      ..loadRequest(Uri.parse(url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('WhatsApp Web'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Backend URL',
            onPressed: () => _showBackendUrlDialog(context),
          ),
          if (!_isLoading)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => _controller.reload(),
            ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(child: CircularProgressIndicator()),
          if (_loadError != null && !_isLoading)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.wifi_off, size: 64, color: Colors.grey.shade600),
                    const SizedBox(height: 16),
                    Text(
                      _loadError!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Backend: ${WhatsAppBackendService.backendBaseUrl}',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () {
                        setState(() => _loadError = null);
                        _controller.reload();
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showBackendUrlDialog(BuildContext context) async {
    final controller = TextEditingController(text: WhatsAppBackendService.backendBaseUrl);
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Backend URL'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'http://192.168.1.5:5000',
            labelText: 'API & WhatsApp Web URL',
          ),
          keyboardType: TextInputType.url,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved != null && saved.isNotEmpty) {
      await WhatsAppBackendService.saveBackendUrl(saved);
      if (mounted) {
        setState(() {
          _loadError = null;
          _isLoading = true;
        });
        _controller.loadRequest(Uri.parse('$saved/whatsapp-web/'));
      }
    }
  }
}
