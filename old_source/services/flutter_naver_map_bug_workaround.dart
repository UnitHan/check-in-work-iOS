import 'dart:async';
import 'package:flutter/foundation.dart';

/// flutter_naver_map 플러그인 메모리 누수 버그 대응 매니저
/// GitHub 이슈: https://github.com/note11g/flutter_naver_map/issues/275
///
/// 알려진 문제:
/// - 네이버 지도 페이지를 열고 닫을 때마다 70~80MB씩 메모리 누수
/// - 가비지 컬렉션으로도 해결되지 않는 네이티브 메모리 누수
/// - 플러그인 개발자가 수정 작업 중 (2024년 11월 기준)
class FlutterNaverMapBugWorkaround {
  static final FlutterNaverMapBugWorkaround _instance =
      FlutterNaverMapBugWorkaround._internal();
  factory FlutterNaverMapBugWorkaround() => _instance;
  FlutterNaverMapBugWorkaround._internal();

  // 지도 초기화 횟수 추적 (버그로 인한 메모리 누수 추정용)
  int _mapInitCount = 0;
  DateTime? _lastMapInit;
  bool _isKnownBugDevice = false;

  /// 알려진 버그 대응 초기화
  void initialize() {
    _detectBugProneDevice();
    debugPrint('🐛 Flutter NaverMap Bug Workaround initialized');
    debugPrint(
      '📋 Known Issue: https://github.com/note11g/flutter_naver_map/issues/275',
    );
  }

  /// 버그 발생 가능성이 높은 디바이스 감지
  void _detectBugProneDevice() {
    // GitHub 이슈에서 확인된 문제 디바이스들
    // - iPhone 15 Pro (iOS 18.0.0)
    // - Android 디바이스들
    // - 모든 플랫폼에서 발생 가능
    _isKnownBugDevice = true; // 모든 디바이스에서 예방 조치 적용

    if (_isKnownBugDevice) {
      debugPrint('⚠️ Device may be affected by NaverMap memory leak bug');
      debugPrint('🔧 Applying preventive measures...');
    }
  }

  /// 지도 초기화 전 버그 대응 체크
  bool shouldInitializeMap() {
    _mapInitCount++;
    _lastMapInit = DateTime.now();

    // 🚨 메모리 누수 위험도 평가
    if (_mapInitCount > 10) {
      debugPrint('🚨 WARNING: NaverMap initialized ${_mapInitCount} times');
      debugPrint('💡 Consider app restart to prevent memory issues');

      // 10회 이상 초기화 시 경고
      if (_mapInitCount > 20) {
        debugPrint('❌ CRITICAL: Too many map initializations');
        debugPrint('🔄 Recommend app restart to prevent crash');
        return false; // 초기화 거부
      }
    }

    return true;
  }

  /// 지도 dispose 시 버그 대응 정리
  Future<void> onMapDispose() async {
    try {
      // GitHub 이슈에서 확인된 바와 같이 dispose만으로는
      // 네이티브 메모리가 정리되지 않음
      debugPrint('🗺️ NaverMap disposed (native memory may still leak)');

      // 추가 정리 작업 (효과 제한적이지만 시도)
      await _attemptForceCleanup();
    } catch (e) {
      debugPrint('❌ Map dispose cleanup failed: $e');
    }
  }

  /// 강제 정리 시도 (효과 제한적)
  Future<void> _attemptForceCleanup() async {
    try {
      // 짧은 대기 후 시스템 GC 유도 시도
      await Future.delayed(const Duration(milliseconds: 100));

      // 플랫폼 채널을 통한 네이티브 정리 시도 (구현 필요)
      debugPrint('🧹 Attempting force cleanup (limited effectiveness)');
    } catch (e) {
      debugPrint('❌ Force cleanup attempt failed: $e');
    }
  }

  /// 예상 메모리 누수량 계산
  double getEstimatedMemoryLeak() {
    // GitHub 이슈에서 확인된 70~80MB per initialization
    const double LEAK_PER_INIT = 75.0; // MB
    return _mapInitCount * LEAK_PER_INIT;
  }

  /// 버그 상태 정보
  Map<String, dynamic> getBugStatus() {
    return {
      'mapInitCount': _mapInitCount,
      'lastMapInit': _lastMapInit?.toIso8601String(),
      'isKnownBugDevice': _isKnownBugDevice,
      'estimatedLeakMB': getEstimatedMemoryLeak(),
      'riskLevel': _getRiskLevel(),
      'recommendation': _getRecommendation(),
      'githubIssueUrl':
          'https://github.com/note11g/flutter_naver_map/issues/275',
      'bugFixCommit': '23f45508f053780b3d40a572371efc85f1446057',
      'bugFixVersion': 'v1.4.1+1',
      'bugFixDate': '2024-04-09',
      'isPluginBugFixed': isPluginBugFixed(),
    };
  }

  /// 위험도 레벨 계산
  String _getRiskLevel() {
    final leakMB = getEstimatedMemoryLeak();
    if (leakMB > 1500) return 'CRITICAL'; // 1.5GB 이상
    if (leakMB > 750) return 'HIGH'; // 750MB 이상
    if (leakMB > 300) return 'MEDIUM'; // 300MB 이상
    return 'LOW';
  }

  /// 권장사항 제공
  String _getRecommendation() {
    // 🎉 버그가 수정되었으므로 권장사항 업데이트
    if (isPluginBugFixed()) {
      final riskLevel = _getRiskLevel();
      switch (riskLevel) {
        case 'CRITICAL':
          return 'App restart recommended (legacy memory accumulation)';
        case 'HIGH':
          return 'Monitor memory usage (bug fixed in current version)';
        case 'MEDIUM':
          return 'Normal operation (bug fixed in current version)';
        default:
          return 'Normal operation with bug-fixed plugin version';
      }
    } else {
      // 구버전 사용 시 기존 권장사항
      final riskLevel = _getRiskLevel();
      switch (riskLevel) {
        case 'CRITICAL':
          return 'App restart strongly recommended';
        case 'HIGH':
          return 'Consider app restart or avoid map reinitialization';
        case 'MEDIUM':
          return 'Monitor memory usage, limit map operations';
        default:
          return 'Continue normal operation with monitoring';
      }
    }
  }

  /// 사용자에게 표시할 경고 메시지
  String? getUserWarningMessage() {
    // 🎉 버그가 수정되었으므로 경고 메시지 조정
    if (isPluginBugFixed()) {
      // 수정된 버전에서는 더 관대한 경고
      final riskLevel = _getRiskLevel();
      if (riskLevel == 'CRITICAL') {
        return '이전 세션의 메모리 누적으로 인해 앱 재시작을 권장합니다. (현재 버전에서 버그 수정됨)';
      }
      return null; // 일반적으로 경고 메시지 표시 안함
    } else {
      // 구버전 사용 시 기존 경고 로직
      final riskLevel = _getRiskLevel();
      if (riskLevel == 'CRITICAL') {
        return '메모리 사용량이 높습니다. 앱을 재시작하는 것을 권장합니다.';
      } else if (riskLevel == 'HIGH') {
        return '지도 사용으로 인한 메모리 증가가 감지되었습니다.';
      }
      return null;
    }
  }

  /// 앱 재시작 권장 여부
  bool shouldRecommendAppRestart() {
    // 🎉 버그가 수정된 버전에서는 더 관대한 재시작 기준
    if (isPluginBugFixed()) {
      return _getRiskLevel() == 'CRITICAL' && _mapInitCount > 30; // 더 높은 임계값
    } else {
      return _getRiskLevel() == 'CRITICAL';
    }
  }

  /// 플러그인 버그 수정 버전 체크 (향후 사용)
  bool isPluginBugFixed() {
    // 🎉 2024년 4월 9일 커밋에서 메모리 누수 버그 수정됨
    // 커밋: 23f45508f053780b3d40a572371efc85f1446057
    // PR #299, Issue #275 해결
    // v1.4.1+1 버전부터 수정 적용

    // 현재 프로젝트에서 v1.4.1+1 버전 사용 중이므로 버그 수정됨
    // pubspec.yaml: flutter_naver_map: ^1.4.1+1
    return true; // ✅ 메모리 누수 버그 수정된 버전 사용 중
  }

  /// 디버그 정보 출력
  void printDebugInfo() {
    final status = getBugStatus();
    debugPrint('🐛 === NaverMap Bug Status ===');
    debugPrint('🎉 Plugin Bug Fixed: ${isPluginBugFixed()}');
    debugPrint('📦 Current Version: v1.4.1+1');
    status.forEach((key, value) {
      debugPrint('   $key: $value');
    });
    debugPrint('🐛 ============================');
  }
}
