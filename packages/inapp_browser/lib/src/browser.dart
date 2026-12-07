import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class Browser extends StatefulWidget {
  final Uri? url;

  const Browser({super.key, required this.url});

  @override
  State<Browser> createState() => _BrowserState();
}

class _BrowserState extends State<Browser> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..addJavaScriptChannel(
        'FlutterApp',
        onMessageReceived: (JavaScriptMessage msg) {
          if (mounted) {
            Navigator.of(context).pop();
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (NavigationRequest request) {
            final url = request.url.toLowerCase();
            if (url.startsWith('roakbot://') ||
                url.contains('roakbot://close') ||
                url == 'about:blank') {
              if (mounted) {
                Navigator.of(context).pop();
              }
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          onWebResourceError: (WebResourceError error) {
            final url = error.url?.toLowerCase() ?? '';
            if (url.startsWith('roakbot://')) {
              if (mounted) {
                Navigator.of(context).pop();
              }
            }
          },
          onPageStarted: (String url) {
            final lower = url.toLowerCase();
            if (lower.startsWith('roakbot://') || lower.contains('roakbot://close')) {
              if (mounted) {
                Navigator.of(context).pop();
              }
              return;
            }
            if (mounted) setState(() => _isLoading = true);
          },
          onPageFinished: (String url) {
            if (mounted) setState(() => _isLoading = false);
            _controller.runJavaScript('''
              window.addEventListener('message', function(event) {
                if (event.data === 'roakbot-close' || event.data === 'close' || (event.data && event.data.type === 'close')) {
                  if (window.FlutterApp) {
                    window.FlutterApp.postMessage('close');
                  }
                }
              });
              document.addEventListener('click', function(e) {
                var target = e.target;
                if (target && (target.closest('.roakbot-close') || target.closest('[data-action="close"]'))) {
                  if (window.FlutterApp) {
                    window.FlutterApp.postMessage('close');
                  }
                }
              });
            ''');
          },
        ),
      );

    if (widget.url != null) {
      _controller.loadRequest(widget.url!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight = (size.height - keyboardHeight - 32).clamp(320.0, size.height);

    final isMobile = size.width < 600;
    final dialogWidth = isMobile
        ? (size.width - 24).clamp(320.0, 400.0)
        : 380.0;
    final dialogHeight = isMobile
        ? (availableHeight * 0.78).clamp(420.0, 580.0)
        : 560.0;

    return PopScope(
      canPop: true,
      child: SizedBox(
        width: dialogWidth,
        height: dialogHeight,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: Colors.white,
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(0, 0, 0, 0.25),
                blurRadius: 25,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              children: [
                WebViewWidget(controller: _controller),
                if (_isLoading)
                  const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF4F46E5)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
