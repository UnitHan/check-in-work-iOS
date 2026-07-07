import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/identity_verification_service.dart';

/// 앱 라이프사이클 및 인증 상태 관리
/// 최초 실행, 인증 상태, 세션 관리를 담당
class AppStateProvider with ChangeNotifier {
  static const String _firstLaunchKey = 'app_first_launch_completed';
  static const String _lastVerificationKey = 'last_verification_timestamp';
  static const String _sessionValidKey = 'session_valid_until';

  final IdentityVerificationService _verificationService;

  bool _isFirstLaunch = true;
  bool _isVerified = false;
  bool _isLoading = true;
  String? _errorMessage;
  DateTime? _lastVerificationTime;

  AppStateProvider() : _verificationService = IdentityVerificationService() {
    _initializeAppState();
  }

  /// 앱 상태 초기화 (외부에서 호출 가능)
  Future<void> initializeAppState() async {
    await _initializeAppState();
  }

  // Getters
  bool get isFirstLaunch => _isFirstLaunch;
  bool get isVerified => _isVerified;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DateTime? get lastVerificationTime => _lastVerificationTime;

  /// 앱 상태 초기화
  Future<void> _initializeAppState() async {
    try {
      _isLoading = true;
      notifyListeners();

      debugPrint('🚀 AppStateProvider: 앱 상태 초기화 시작');

      // 1. 최초 실행 여부 확인
      await _checkFirstLaunch();

      // 2. 인증 상태 확인
      await _checkVerificationStatus();

      // 3. 세션 유효성 검증
      if (_isVerified) {
        await _validateSession();
      }
    } catch (e) {
      _errorMessage = '앱 초기화 중 오류가 발생했습니다: $e';
      debugPrint('App initialization error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 최초 실행 여부 확인
  Future<void> _checkFirstLaunch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final hasLaunched = prefs.getBool(_firstLaunchKey) ?? false;

      // 🔍 상세 디버깅: SharedPreferences 전체 키 확인
      final allKeys = prefs.getKeys();
      print('🗃️ SharedPreferences 전체 키: $allKeys');
      print('📅 $_firstLaunchKey 값: $hasLaunched');

      // 인증 상태 우선 확인 - 인증이 완료되어 있다면 첫 실행이 아님
      final isVerified = await _verificationService.isVerified();
      print('🔐 VerificationService.isVerified(): $isVerified');

      if (isVerified) {
        // 인증이 완료되어 있다면 첫 실행이 아님
        _isFirstLaunch = false;
        print('✅ 인증 완료 상태 확인됨 → _isFirstLaunch = false');
      } else {
        // 인증이 없다면 SharedPreferences만 확인
        _isFirstLaunch = !hasLaunched;
        print('❌ 미인증 상태 → SharedPrefs 기준으로 판단: $_isFirstLaunch');
      }

      print(
        '📊 FirstLaunch 최종 결과: SharedPrefs=$hasLaunched, Verified=$isVerified, Result=$_isFirstLaunch',
      );
    } catch (e) {
      print('💥 FirstLaunch 체크 오류: $e');
      _isFirstLaunch = true; // 안전을 위해 최초 실행으로 처리
    }
  }

  /// 인증 상태 확인
  Future<void> _checkVerificationStatus() async {
    try {
      _isVerified = await _verificationService.isVerified();

      if (_isVerified) {
        final prefs = await SharedPreferences.getInstance();
        final lastVerificationMs = prefs.getInt(_lastVerificationKey);
        if (lastVerificationMs != null) {
          _lastVerificationTime = DateTime.fromMillisecondsSinceEpoch(
            lastVerificationMs,
          );
        }
      }

      debugPrint('Verification status: $_isVerified');
    } catch (e) {
      debugPrint('Verification status check error: $e');
      _isVerified = false;
    }
  }

  /// 세션 유효성 검증
  Future<void> _validateSession() async {
    try {
      final isValid = await _verificationService.validateSession();

      if (!isValid) {
        _isVerified = false;
        _isFirstLaunch = true;
        await _clearSessionData();
        debugPrint('Session expired, requiring re-verification');
      }
    } catch (e) {
      debugPrint('Session validation error: $e');
      _isVerified = false;
    }
  }

  /// 본인인증 완료 처리
  Future<bool> completeVerification() async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final prefs = await SharedPreferences.getInstance();

      // 1. 최초 실행 완료 플래그 저장
      await prefs.setBool(_firstLaunchKey, true);

      // 2. 인증 시간 기록
      final now = DateTime.now();
      await prefs.setInt(_lastVerificationKey, now.millisecondsSinceEpoch);

      // 3. 세션 유효 시간 설정 (30일)
      final sessionValidUntil = now.add(const Duration(days: 30));
      await prefs.setInt(
        _sessionValidKey,
        sessionValidUntil.millisecondsSinceEpoch,
      );

      // 4. 상태 업데이트
      _isFirstLaunch = false;
      _isVerified = true;
      _lastVerificationTime = now;

      debugPrint('Verification completed successfully');
      return true;
    } catch (e) {
      _errorMessage = '인증 완료 처리 중 오류가 발생했습니다: $e';
      debugPrint('Complete verification error: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 앱 상태 리프레시
  Future<void> refreshAppState() async {
    await _initializeAppState();
  }

  /// 인증 상태 리셋 (로그아웃)
  Future<void> resetAuthentication() async {
    try {
      _isLoading = true;
      notifyListeners();

      // 1. 보안 서비스에서 데이터 삭제
      await _verificationService.resetVerification();

      // 2. SharedPreferences 데이터 삭제
      await _clearSessionData();

      // 3. 상태 초기화
      _isFirstLaunch = true;
      _isVerified = false;
      _lastVerificationTime = null;
      _errorMessage = null;

      debugPrint('Authentication reset completed');
    } catch (e) {
      _errorMessage = '인증 리셋 중 오류가 발생했습니다: $e';
      debugPrint('Reset authentication error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 세션 데이터 삭제
  Future<void> _clearSessionData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_firstLaunchKey);
      await prefs.remove(_lastVerificationKey);
      await prefs.remove(_sessionValidKey);
    } catch (e) {
      debugPrint('Clear session data error: $e');
    }
  }

  /// 앱 상태 진단 정보 (디버깅용)
  Future<Map<String, dynamic>> getAppStateDiagnostics() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final securityStatus = await _verificationService.getSecurityStatus();

      return {
        'app_state': {
          'isFirstLaunch': _isFirstLaunch,
          'isVerified': _isVerified,
          'isLoading': _isLoading,
          'lastVerificationTime': _lastVerificationTime?.toIso8601String(),
          'errorMessage': _errorMessage,
        },
        'shared_preferences': {
          'firstLaunchCompleted': prefs.getBool(_firstLaunchKey),
          'lastVerificationTimestamp': prefs.getInt(_lastVerificationKey),
          'sessionValidUntil': prefs.getInt(_sessionValidKey),
        },
        'security_service': securityStatus.toString(),
      };
    } catch (e) {
      return {'error': 'Failed to get diagnostics: $e'};
    }
  }

  /// 에러 메시지 클리어
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// 앱 상태가 준비되었는지 확인
  bool get isAppReady => !_isLoading && _errorMessage == null;

  /// 인증이 필요한지 확인
  bool get needsVerification => _isFirstLaunch || !_isVerified;

  /// 세션 만료까지 남은 시간
  Duration? get timeUntilSessionExpiry {
    if (_lastVerificationTime == null) return null;

    final expiryTime = _lastVerificationTime!.add(const Duration(days: 30));
    final now = DateTime.now();

    if (now.isAfter(expiryTime)) {
      return null; // 이미 만료됨
    }

    return expiryTime.difference(now);
  }

  /// 인증 완료 처리 - 최초 실행 상태와 인증 상태 업데이트
  Future<void> markVerificationComplete() async {
    try {
      print('🚀 markVerificationComplete 시작');
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();

      // 최초 실행 완료 마킹
      await prefs.setBool(_firstLaunchKey, true);
      print('💾 SharedPreferences $_firstLaunchKey = true 저장 완료');

      // 인증 시간 저장
      await prefs.setInt(_lastVerificationKey, now.millisecondsSinceEpoch);
      print(
        '⏰ SharedPreferences $_lastVerificationKey = ${now.millisecondsSinceEpoch} 저장 완료',
      );

      // 상태 업데이트
      _isFirstLaunch = false;
      _isVerified = true;
      _lastVerificationTime = now;

      print('🔄 내부 상태 업데이트: _isFirstLaunch=false, _isVerified=true');

      // 저장 확인
      final checkHasLaunched = prefs.getBool(_firstLaunchKey);
      print('✅ 저장 확인: $_firstLaunchKey = $checkHasLaunched');

      debugPrint('인증 완료 처리: firstLaunch=false, verified=true');
      notifyListeners();
      print('📢 notifyListeners() 호출 완료');
    } catch (e) {
      print('💥 markVerificationComplete 오류: $e');
    }
  }

  /// 세션 갱신 (선택적)
  Future<bool> renewSession() async {
    if (!_isVerified) return false;

    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();

      await prefs.setInt(_lastVerificationKey, now.millisecondsSinceEpoch);
      _lastVerificationTime = now;

      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Session renewal error: $e');
      return false;
    }
  }
}
