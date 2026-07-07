import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'dart:developer' as developer;
import 'providers/attendance_provider.dart';
import 'providers/realtime_tracking_provider.dart';
import 'providers/address_provider.dart';
import 'providers/workplace_provider.dart';
import 'providers/app_state_provider.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 메모리 최적화 설정
  _optimizeMemoryUsage();

  // 네이버 지도 초기화 (안정성을 위해 앱 시작시 초기화)
  await _initializeNaverMap();

  runApp(const MyApp());
}

/// 메모리 사용량 극한 최적화 (네이버 지도 그래픽 메모리 대폭 절약)
void _optimizeMemoryUsage() {
  // 이미지 캐시 극한 제한 (그래픽 메모리 대폭 절약)
  PaintingBinding.instance.imageCache.maximumSize = 10; // 20 → 10 (극한 최적화)
  PaintingBinding.instance.imageCache.maximumSizeBytes =
      4 * 1024 * 1024; // 8MB → 4MB (극한 최적화)

  // 모든 이미지 캐시 완전 정리
  PaintingBinding.instance.imageCache.clear();
  PaintingBinding.instance.imageCache.clearLiveImages();

  // 추가적인 Flutter 엔진 메모리 최적화
  try {
    // 렌더링 캐시도 정리 (가능한 경우)
    WidgetsBinding.instance.reassembleApplication();
  } catch (e) {
    developer.log('렌더링 캐시 정리 실패: $e');
  }

  developer.log('✅ 극한 메모리 최적화: 이미지 캐시 10개, 4MB 제한 + 전체 캐시 정리');
}

/// 네이버 지도 초기화 (올바른 방법)
Future<void> _initializeNaverMap() async {
  try {
    // 네이버 지도 초기화 - 올바른 방법
    await FlutterNaverMap().init(
      clientId: '1ovwfwv1ir',
      onAuthFailed: (ex) {
        developer.log('네이버 지도 인증 실패: $ex');
      },
    );
    developer.log('✅ 네이버 지도 초기화 완료');
  } catch (e) {
    developer.log('❌ 네이버 지도 초기화 실패: $e');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => AppStateProvider()),
        ChangeNotifierProvider(create: (context) => AttendanceProvider()),
        ChangeNotifierProvider(create: (context) => RealtimeTrackingProvider()),
        ChangeNotifierProvider(create: (context) => AddressProvider()),
        ChangeNotifierProvider(create: (context) => WorkplaceProvider()),
      ],
      child: MaterialApp(
        title: '출근하자',
        theme: ThemeData(
          primarySwatch: Colors.brown, // Sand Beige와 어울리는 브라운 계열
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFFEAD9C4), // Sand Beige 배경
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFEAD9C4), // Sand Beige를 기본 색상으로
            brightness: Brightness.light,
            surface: const Color(0xFFEAD9C4), // Sand Beige 표면 색상
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFFEAD9C4), // Sand Beige 앱바
            foregroundColor: Color(0xFF3E2723), // 다크 브라운 텍스트
            elevation: 0,
          ),
        ),
        home: const SplashScreen(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
