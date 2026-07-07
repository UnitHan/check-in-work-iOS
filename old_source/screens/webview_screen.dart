import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../providers/attendance_provider.dart';

class WebViewScreen extends StatefulWidget {
  final String title;
  final String url;
  final bool isCheckIn;

  const WebViewScreen({
    super.key,
    required this.title,
    required this.url,
    required this.isCheckIn,
  });

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeWebView();
  }

  void _initializeWebView() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            if (progress == 100) {
              setState(() {
                _isLoading = false;
              });
            }
          },
          onPageStarted: (String url) {
            setState(() {
              _isLoading = true;
            });
          },
          onPageFinished: (String url) {
            setState(() {
              _isLoading = false;
            });
            _injectJavaScript();
          },
          onNavigationRequest: (NavigationRequest request) {
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  void _injectJavaScript() {
    // JavaScript를 주입하여 업무 시작 또는 업무 종료 버튼 클릭 감지
    final script = '''
      function checkForButtons() {
        const buttons = document.querySelectorAll('button, input[type="button"], input[type="submit"]');
        buttons.forEach(button => {
          const text = button.textContent || button.value || '';
          if (text.includes('업무 시작') || text.includes('업무 종료') || 
              text.includes('출근') || text.includes('퇴근')) {
            button.addEventListener('click', function() {
              window.flutter_inappwebview.callHandler('buttonClicked', text);
            });
          }
        });
      }
      
      // DOM이 로드된 후 실행
      if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', checkForButtons);
      } else {
        checkForButtons();
      }
      
      // 동적으로 생성되는 버튼을 위한 MutationObserver
      const observer = new MutationObserver(checkForButtons);
      observer.observe(document.body, { childList: true, subtree: true });
    ''';

    _controller.runJavaScript(script);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Color(0xFF1E3A8A), // 웹뷰 앱바와 동일한 색상
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          backgroundColor: const Color(0xFF1E3A8A),
          leading: IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              onPressed: () => _controller.reload(),
            ),
          ],
        ),
        body: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_isLoading) const Center(child: CircularProgressIndicator()),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          heroTag: "webview_manual_completion",
          onPressed: _handleManualCompletion,
          backgroundColor: widget.isCheckIn ? Colors.green : Colors.orange,
          child: Icon(
            widget.isCheckIn ? Icons.login : Icons.logout,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  void _handleManualCompletion() {
    final provider = Provider.of<AttendanceProvider>(context, listen: false);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${widget.isCheckIn ? "출근" : "퇴근"} 인증 완료'),
        content: Text('${widget.isCheckIn ? "출근" : "퇴근"} 인증을 완료하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () {
              if (widget.isCheckIn) {
                provider.checkIn();
                _showToast('출근 인증 완료');
              } else {
                provider.checkOut();
                _showToast('퇴근 인증 완료');
              }
              Navigator.of(context).pop(); // 다이얼로그 닫기
              Navigator.of(context).pop(); // 웹뷰 화면 닫기
            },
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  void _showToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      timeInSecForIosWeb: 1,
      backgroundColor: Colors.black87,
      textColor: Colors.white,
      fontSize: 16.0,
    );
  }
}
