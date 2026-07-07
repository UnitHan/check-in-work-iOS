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

  @override
  void dispose() {
    // 웹뷰 화면을 나갈 때 시스템 상태바를 홈 화면과 동일하게 복원
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Color(0xFF4285F4), // 홈 화면 헤더 색상
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
    );
    super.dispose();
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
    // JavaScript를 주입하여 docswave 페이지의 출근/퇴근 버튼 클릭 감지
    final script = '''
      console.log('Flutter WebView: JavaScript 인젝션 시작');
      
      function showFlutterAttendancePopup(actionType) {
        console.log('Flutter WebView: 출퇴근 액션 감지 - ' + actionType);
        
        // Flutter 앱으로 메시지 전송 (다양한 방식으로 시도)
        try {
          // 방법 1: postMessage 사용
          window.parent.postMessage({
            type: 'ATTENDANCE_ACTION',
            action: actionType,
            timestamp: Date.now()
          }, '*');
          
          // 방법 2: 커스텀 이벤트 발생
          const event = new CustomEvent('flutterAttendance', {
            detail: { action: actionType }
          });
          document.dispatchEvent(event);
          
          // 방법 3: URL 변경으로 감지 (fallback)
          const currentUrl = window.location.href;
          window.location.hash = '#flutter_attendance_' + actionType + '_' + Date.now();
          
        } catch (error) {
          console.error('Flutter WebView: 메시지 전송 실패', error);
        }
      }
      
      function checkForAttendanceButtons() {
        console.log('Flutter WebView: 버튼 체크 시작');
        
        // 다양한 셀렉터로 버튼 찾기
        const selectors = [
          'button', 'input[type="button"]', 'input[type="submit"]',
          '.btn', '.button', '[role="button"]',
          'a[href*="attendance"]', 'a[href*="checkin"]', 'a[href*="checkout"]',
          '*[onclick*="출근"]', '*[onclick*="퇴근"]', '*[onclick*="업무"]'
        ];
        
        selectors.forEach(selector => {
          try {
            const elements = document.querySelectorAll(selector);
            elements.forEach(element => {
              const text = (element.textContent || element.value || element.innerText || '').trim();
              const title = element.title || '';
              const ariaLabel = element.getAttribute('aria-label') || '';
              const className = element.className || '';
              const id = element.id || '';
              
              // 출근 관련 키워드
              const checkInKeywords = ['출근', '업무시작', '업무 시작', 'check in', 'checkin', 'start work', '근무시작'];
              // 퇴근 관련 키워드
              const checkOutKeywords = ['퇴근', '업무종료', '업무 종료', 'check out', 'checkout', 'end work', '근무종료'];
              
              const fullText = (text + ' ' + title + ' ' + ariaLabel + ' ' + className + ' ' + id).toLowerCase();
              
              let isCheckIn = checkInKeywords.some(keyword => fullText.includes(keyword.toLowerCase()));
              let isCheckOut = checkOutKeywords.some(keyword => fullText.includes(keyword.toLowerCase()));
              
              if (isCheckIn || isCheckOut) {
                console.log('Flutter WebView: 출퇴근 버튼 발견', {
                  text: text,
                  isCheckIn: isCheckIn,
                  isCheckOut: isCheckOut,
                  element: element
                });
                
                // 기존 이벤트 리스너 제거 (중복 방지)
                element.removeEventListener('click', element._flutterClickHandler);
                
                // 새 이벤트 리스너 추가
                element._flutterClickHandler = function(event) {
                  console.log('Flutter WebView: 출퇴근 버튼 클릭됨', text);
                  
                  // 잠시 후 팝업 표시 (서버 처리 시간 고려)
                  setTimeout(() => {
                    if (isCheckIn) {
                      showFlutterAttendancePopup('checkin');
                    } else if (isCheckOut) {
                      showFlutterAttendancePopup('checkout');
                    }
                  }, 1000); // 1초 후 팝업
                };
                
                element.addEventListener('click', element._flutterClickHandler, true);
              }
            });
          } catch (error) {
            console.error('Flutter WebView: 셀렉터 처리 오류', selector, error);
          }
        });
      }
      
      // 페이지 로드 완료 후 실행
      function initializeAttendanceDetection() {
        console.log('Flutter WebView: 출퇴근 감지 초기화');
        checkForAttendanceButtons();
        
        // 주기적으로 새로운 버튼 체크 (SPA 대응)
        setInterval(checkForAttendanceButtons, 2000);
      }
      
      // DOM 준비 상태에 따라 실행
      if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', initializeAttendanceDetection);
      } else {
        initializeAttendanceDetection();
      }
      
      // MutationObserver로 동적 콘텐츠 감지
      const observer = new MutationObserver(function(mutations) {
        let shouldCheck = false;
        mutations.forEach(mutation => {
          if (mutation.type === 'childList' && mutation.addedNodes.length > 0) {
            shouldCheck = true;
          }
        });
        if (shouldCheck) {
          setTimeout(checkForAttendanceButtons, 500);
        }
      });
      
      observer.observe(document.body, {
        childList: true,
        subtree: true,
        attributes: false
      });
      
      console.log('Flutter WebView: JavaScript 인젝션 완료');
    ''';

    _controller.runJavaScript(script).then((_) {
      print('✅ JavaScript 인젝션 완료');
      
      // URL 변경 감지를 위한 추가 리스너
      _controller.setNavigationDelegate(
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
            print('📄 페이지 로드 시작: $url');
          },
          onPageFinished: (String url) {
            setState(() {
              _isLoading = false;
            });
            print('📄 페이지 로드 완료: $url');
            
            // URL에서 출퇴근 액션 감지
            if (url.contains('#flutter_attendance_')) {
              _handleUrlAttendanceAction(url);
            }
            
            // 페이지 로드 완료 후 다시 JavaScript 인젝션
            Future.delayed(const Duration(milliseconds: 1000), () {
              _injectJavaScript();
            });
          },
          onNavigationRequest: (NavigationRequest request) {
            print('🌐 네비게이션 요청: ${request.url}');
            
            // URL에서 출퇴근 액션 감지
            if (request.url.contains('#flutter_attendance_')) {
              _handleUrlAttendanceAction(request.url);
            }
            
            return NavigationDecision.navigate;
          },
        ),
      );
    }).catchError((error) {
      print('❌ JavaScript 인젝션 실패: $error');
    });
  }
  
  void _handleUrlAttendanceAction(String url) {
    if (url.contains('#flutter_attendance_checkin')) {
      print('🔔 출근 액션 감지됨');
      Future.delayed(const Duration(milliseconds: 500), () {
        _showAttendanceCompletionPopup(true);
      });
    } else if (url.contains('#flutter_attendance_checkout')) {
      print('🔔 퇴근 액션 감지됨');
      Future.delayed(const Duration(milliseconds: 500), () {
        _showAttendanceCompletionPopup(false);
      });
    }
  }
  
  void _showAttendanceCompletionPopup(bool isCheckIn) {
    if (!mounted) return;
    
    final provider = Provider.of<AttendanceProvider>(context, listen: false);
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              isCheckIn ? Icons.login : Icons.logout,
              color: isCheckIn ? Colors.green : Colors.orange,
            ),
            const SizedBox(width: 8),
            Text('${isCheckIn ? "출근" : "퇴근"} 인증'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${isCheckIn ? "출근" : "퇴근"} 처리하시겠습니까?'),
            const SizedBox(height: 8),
            Text(
              '웹에서 ${isCheckIn ? "출근" : "퇴근"} 인증이 완료되었습니다.',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('취소'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isCheckIn ? Colors.green : Colors.orange,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (isCheckIn) {
                provider.checkIn();
                _showToast('✅ 출근 인증 완료');
              } else {
                provider.checkOut();
                _showToast('✅ 퇴근 인증 완료');
              }
              Navigator.of(context).pop(); // 다이얼로그 닫기
              Navigator.of(context).pop(); // 웹뷰 화면 닫기
            },
            child: Text('${isCheckIn ? "출근" : "퇴근"} 확인'),
          ),
        ],
      ),
    );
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
            onPressed: () {
              // 웹뷰 닫을 때 상태바 복원
              SystemChrome.setSystemUIOverlayStyle(
                const SystemUiOverlayStyle(
                  statusBarColor: Color(0xFF4285F4), // 홈 화면 헤더 색상
                  statusBarIconBrightness: Brightness.light,
                  statusBarBrightness: Brightness.dark,
                ),
              );
              Navigator.of(context).pop();
            },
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
    _showAttendanceCompletionPopup(widget.isCheckIn);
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
