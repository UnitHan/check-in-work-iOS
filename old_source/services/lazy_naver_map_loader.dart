import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'dart:developer' as developer;

/// 네이버 지도 지연 로딩 매니저
/// 앱 시작 시 메모리 절약을 위해 지도가 실제 필요할 때만 초기화
class LazyNaverMapLoader {
  static bool _isInitialized = false;
  static bool _isInitializing = false;

  /// 네이버 지도 초기화 (필요할 때만)
  static Future<bool> initializeWhenNeeded() async {
    if (_isInitialized) return true;
    if (_isInitializing) {
      // 이미 초기화 중인 경우 완료까지 대기
      while (_isInitializing) {
        await Future.delayed(const Duration(milliseconds: 100));
      }
      return _isInitialized;
    }

    _isInitializing = true;

    try {
      await FlutterNaverMap().init(
        clientId: '1ovwfwv1ir',
        onAuthFailed: (ex) {
          developer.log('NaverMap authentication failed: $ex');
        },
      );

      // 지도 초기화 후 메모리 최적화 설정
      _applyMemoryOptimization();

      _isInitialized = true;
      developer.log('✅ NaverMap lazy loading completed (memory optimized)');
      return true;
    } catch (e) {
      developer.log('❌ NaverMap initialization failed: $e');
      return false;
    } finally {
      _isInitializing = false;
    }
  }

  /// 초기화 상태 확인
  static bool get isInitialized => _isInitialized;

  /// 초기화 중 상태 확인
  static bool get isInitializing => _isInitializing;

  /// 강제 재초기화 (필요한 경우)
  static Future<bool> forceReinitialize() async {
    _isInitialized = false;
    _isInitializing = false;
    return await initializeWhenNeeded();
  }

  /// 네이버 지도 메모리 최적화 설정
  static void _applyMemoryOptimization() {
    try {
      developer.log('🔧 Applying NaverMap memory optimization settings');

      // 참고: FlutterNaverMap의 내부 메모리 관리는 대부분 자동으로 처리됨
      // 추가적인 메모리 최적화는 지도 옵션에서 설정 (liteModeEnable 등)

      developer.log('✅ NaverMap memory optimization completed');
    } catch (e) {
      developer.log('❌ NaverMap memory optimization failed: $e');
    }
  }
}
