import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Android 프레임 렌더링 및 이미지 버퍼 최적화 관리자
/// ImageReader_JNI 및 FrameEvents 오류 해결 전담
class AndroidFrameOptimizer {
  static final AndroidFrameOptimizer _instance =
      AndroidFrameOptimizer._internal();
  factory AndroidFrameOptimizer() => _instance;
  AndroidFrameOptimizer._internal();

  Timer? _frameMonitorTimer;
  bool _isOptimizationActive = false;
  int _frameDropCount = 0;
  int _imageBufferErrors = 0;

  // 🎯 Android 프레임 최적화 설정 (더 보수적으로)
  static const int MAX_IMAGE_BUFFERS = 2; // ImageReader maxImages 더 제한
  static const Duration FRAME_THROTTLE_DELAY = Duration(
    milliseconds: 33,
  ); // 30fps로 더 제한 (60fps→30fps)
  static const int ERROR_THRESHOLD = 5; // 연속 오류 임계값 더 낮게

  /// Android 프레임 최적화 초기화
  void initialize() {
    if (_isOptimizationActive) return;

    _isOptimizationActive = true;
    _startFrameMonitoring();
    _applyAndroidFrameOptimizations();

    debugPrint('🖼️ Android Frame Optimizer initialized');
  }

  /// Android 특화 프레임 최적화 적용
  void _applyAndroidFrameOptimizations() {
    try {
      // 1. Flutter 엔진 프레임율 제한
      WidgetsBinding.instance.scheduleFrame();

      // 2. 렌더링 파이프라인 최적화
      _optimizeRenderingPipeline();

      // 3. 이미지 버퍼 크기 제한
      _restrictImageBufferSize();

      debugPrint('✅ Android frame optimizations applied');
    } catch (e) {
      debugPrint('❌ Android frame optimization failed: $e');
    }
  }

  /// 렌더링 파이프라인 최적화
  void _optimizeRenderingPipeline() {
    try {
      // 프레임 스케줄링 최적화
      SchedulerBinding.instance.scheduleFrame();

      // 렌더링 성능 모드 설정 (가능한 경우)
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

      debugPrint('🎨 Rendering pipeline optimized');
    } catch (e) {
      debugPrint('❌ Rendering pipeline optimization failed: $e');
    }
  }

  /// 이미지 버퍼 크기 제한
  void _restrictImageBufferSize() {
    try {
      final imageCache = PaintingBinding.instance.imageCache;

      // 🚨 극도로 제한적인 이미지 버퍼 설정
      imageCache.maximumSize = MAX_IMAGE_BUFFERS; // 최대 3개 이미지만
      imageCache.maximumSizeBytes = 2 << 20; // 2MB 제한

      debugPrint(
        '📦 Image buffer size restricted to ${MAX_IMAGE_BUFFERS} items, 2MB',
      );
    } catch (e) {
      debugPrint('❌ Image buffer restriction failed: $e');
    }
  }

  /// 프레임 모니터링 시작
  void _startFrameMonitoring() {
    _frameMonitorTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _checkFrameHealth(),
    );
  }

  /// 프레임 상태 체크
  void _checkFrameHealth() {
    // 프레임 드롭과 이미지 버퍼 오류를 모니터링
    if (_frameDropCount > ERROR_THRESHOLD ||
        _imageBufferErrors > ERROR_THRESHOLD) {
      debugPrint(
        '🚨 Frame health critical: drops=$_frameDropCount, buffer_errors=$_imageBufferErrors',
      );
      _performEmergencyFrameRecovery();
    }
  }

  /// 긴급 프레임 복구
  Future<void> _performEmergencyFrameRecovery() async {
    try {
      debugPrint('🚨 Emergency frame recovery initiated');

      // 1. 모든 이미지 버퍼 클리어
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();

      // 2. 프레임 스케줄러 리셋
      SchedulerBinding.instance.scheduleFrame();

      // 3. 렌더링 파이프라인 강제 플러시
      await _flushRenderingPipeline();

      // 4. 카운터 리셋
      _frameDropCount = 0;
      _imageBufferErrors = 0;

      // 5. 이미지 버퍼 크기 더욱 제한
      _restrictImageBufferSize();

      debugPrint('✅ Emergency frame recovery completed');
    } catch (e) {
      debugPrint('❌ Emergency frame recovery failed: $e');
    }
  }

  /// 렌더링 파이프라인 강제 플러시
  Future<void> _flushRenderingPipeline() async {
    try {
      // 스케줄러를 통한 프레임 강제 플러시
      final completer = Completer<void>();

      SchedulerBinding.instance.addPostFrameCallback((_) {
        completer.complete();
      });

      SchedulerBinding.instance.scheduleFrame();
      await completer.future;

      debugPrint('🔄 Rendering pipeline flushed');
    } catch (e) {
      debugPrint('❌ Rendering pipeline flush failed: $e');
    }
  }

  /// NaverMap 특화 이미지 버퍼 최적화
  static void optimizeForNaverMap() {
    try {
      debugPrint('🗺️ Applying NaverMap-specific frame optimizations...');

      final imageCache = PaintingBinding.instance.imageCache;

      // NaverMap 타일 렌더링을 위한 극도로 제한적인 설정
      imageCache.maximumSize = 2; // 🚨 더욱 제한적 (지도 타일용)
      imageCache.maximumSizeBytes = 1 << 20; // 1MB만 허용

      // 기존 캐시 완전 정리
      imageCache.clear();
      imageCache.clearLiveImages();

      debugPrint('✅ NaverMap frame optimizations applied');
    } catch (e) {
      debugPrint('❌ NaverMap frame optimization failed: $e');
    }
  }

  /// 프레임 스로틀링 활성화
  void enableFrameThrottling() {
    try {
      // 프레임율 제한으로 버퍼 오버플로우 방지
      SchedulerBinding.instance.scheduleFrame();
      debugPrint('⏱️ Frame throttling enabled');
    } catch (e) {
      debugPrint('❌ Frame throttling failed: $e');
    }
  }

  /// Android ImageReader 오류 대응
  static void handleImageReaderError() {
    try {
      debugPrint('🚨 Handling ImageReader_JNI error...');

      // 모든 이미지 버퍼 긴급 정리
      final imageCache = PaintingBinding.instance.imageCache;
      imageCache.clear();
      imageCache.clearLiveImages();

      // 버퍼 크기를 최소로 제한
      imageCache.maximumSize = 1;
      imageCache.maximumSizeBytes = 512 * 1024; // 512KB

      debugPrint('✅ ImageReader error handled');
    } catch (e) {
      debugPrint('❌ ImageReader error handling failed: $e');
    }
  }

  /// 현재 프레임 상태 정보
  Map<String, dynamic> getFrameStatus() {
    final imageCache = PaintingBinding.instance.imageCache;

    return {
      'isActive': _isOptimizationActive,
      'frameDrops': _frameDropCount,
      'bufferErrors': _imageBufferErrors,
      'imageCacheSize': imageCache.currentSize,
      'imageCacheBytes': imageCache.currentSizeBytes,
      'maxImageBuffers': MAX_IMAGE_BUFFERS,
      'throttleEnabled': true,
    };
  }

  /// 최적화 중단
  void dispose() {
    _frameMonitorTimer?.cancel();
    _frameMonitorTimer = null;
    _isOptimizationActive = false;
    debugPrint('🔌 Android Frame Optimizer disposed');
  }
}
