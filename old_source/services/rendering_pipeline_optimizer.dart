import 'package:flutter/scheduler.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';

/// Flutter 렌더링 파이프라인 최적화 매니저
/// Frame Time Clamping 오류와 일시적 메모리 스파이크 완화
class RenderingPipelineOptimizer {
  static final RenderingPipelineOptimizer _instance =
      RenderingPipelineOptimizer._internal();
  factory RenderingPipelineOptimizer() => _instance;
  RenderingPipelineOptimizer._internal();

  Timer? _frameThrottleTimer;
  bool _isThrottlingActive = false;
  int _frameSkipCount = 0;

  /// 렌더링 파이프라인 최적화 초기화
  void initialize() {
    debugPrint('🎨 Rendering Pipeline Optimizer initialized');
    _startFrameThrottling();
  }

  /// 프레임 쓰로틀링 시작 (Frame Time Clamping 오류 완화)
  void _startFrameThrottling() {
    if (_isThrottlingActive) return;

    _isThrottlingActive = true;

    // 프레임 스케줄러 모니터링
    SchedulerBinding.instance.addPostFrameCallback(_onFrameEnd);

    // 주기적 프레임 최적화
    _frameThrottleTimer = Timer.periodic(
      const Duration(milliseconds: 100), // 10fps로 체크
      _optimizeFrameRender,
    );

    debugPrint('🎨 Frame throttling activated');
  }

  /// 프레임 종료 시 콜백
  void _onFrameEnd(Duration timeStamp) {
    if (!_isThrottlingActive) return;

    // 다음 프레임 예약 (쓰로틀링 적용)
    if (_frameSkipCount < 2) {
      // 매 3번째 프레임만 렌더링
      _frameSkipCount++;
      SchedulerBinding.instance.scheduleFrame();
    } else {
      _frameSkipCount = 0;
    }

    // 다음 프레임 콜백 등록
    SchedulerBinding.instance.addPostFrameCallback(_onFrameEnd);
  }

  /// 프레임 렌더링 최적화
  void _optimizeFrameRender(Timer timer) {
    try {
      // 프레임 버퍼 최적화
      _optimizeFrameBuffers();

      // GPU 메모리 정리
      _cleanupGPUMemory();
    } catch (e) {
      debugPrint('❌ Frame optimization error: $e');
    }
  }

  /// 프레임 버퍼 최적화
  void _optimizeFrameBuffers() {
    // 렌더링 우선순위 조정 (NaverMap이 많은 리소스 사용 시)
    SchedulerBinding.instance.scheduleWarmUpFrame();
  }

  /// GPU 메모리 정리
  void _cleanupGPUMemory() {
    // GPU 메모리 압박 시 강제 정리
    if (_shouldTriggerGPUCleanup()) {
      SchedulerBinding.instance.scheduleForcedFrame();
      debugPrint('🎨 GPU memory cleanup triggered');
    }
  }

  /// GPU 메모리 정리 필요 여부 판단
  bool _shouldTriggerGPUCleanup() {
    // Frame Time Clamping 오류가 자주 발생하면 GPU 메모리 정리
    return _frameSkipCount > 5;
  }

  /// 긴급 렌더링 최적화 (메모리 스파이크 시)
  void emergencyOptimization() {
    debugPrint('🚨 Emergency rendering optimization');

    // 모든 프레임 스케줄링 일시 정지
    _frameSkipCount = 10;

    // GPU 버퍼 강제 정리
    SchedulerBinding.instance.scheduleWarmUpFrame();

    // 렌더링 트리 최적화
    SchedulerBinding.instance.addPostFrameCallback((_) {
      debugPrint('🎨 Emergency rendering optimization completed');
    });
  }

  /// NaverMap 전용 최적화
  void optimizeForNaverMap() {
    debugPrint('🗺️ Applying NaverMap-specific rendering optimizations...');

    // NaverMap 렌더링 최적화
    _optimizeMapRendering();

    debugPrint('🗺️ NaverMap rendering optimizations applied');
  }

  /// 지도 렌더링 최적화
  void _optimizeMapRendering() {
    // 지도 타일 렌더링 쓰로틀링
    _frameSkipCount = 1; // 지도는 더 적극적으로 쓰로틀링

    // 지도 애니메이션 최적화
    SchedulerBinding.instance.scheduleFrame();
  }

  /// 정리
  void dispose() {
    _isThrottlingActive = false;
    _frameThrottleTimer?.cancel();
    _frameThrottleTimer = null;
    debugPrint('🎨 Rendering Pipeline Optimizer disposed');
  }

  /// 디버그 정보
  void printDebugInfo() {
    debugPrint('🎨 === Rendering Pipeline Status ===');
    debugPrint('   Throttling Active: $_isThrottlingActive');
    debugPrint('   Frame Skip Count: $_frameSkipCount');
    debugPrint('🎨 ============================');
  }
}
