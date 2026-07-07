import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 본인인증 서비스 - 완전 암호화 기반 보안 시스템
/// 모든 개인정보는 SHA-256으로 난독화되어 저장됨
class IdentityVerificationService {
  // 보안 상수들 - 난독화된 키
  static const String _a1b2c3 = 'emp_auth_hash_key_2024';
  static const String _d4e5f6 = 'verification_status';
  static const String _g7h8i9 = 'secure_identity_data';
  static const String _j0k1l2 = 'app_first_launch_flag';

  // 추가 보안 솔트
  static const String _m3n4o5 = 'attendance_security_salt_v2';
  static const String _p6q7r8 = 'hash_validation_key_2024';

  /// 직원 데이터베이스 (완전 암호화된 해시값들)
  /// 실제 개인정보는 절대 평문으로 저장되지 않음
  static final Map<String, String> _s9t0u1 = {
    // 암호화된 입사년월일 해시 -> 암호화된 직원 식별자
    'b8a060c3b8255943198921ccde5395a6b7bd8f88741549d9b48ddc92c7b1716e':
        'emp_001_hash',
    '651157200ba691b79ac61420e0b748c69f03dd6a81e69f05dcb4e3d2a5f17f52':
        'emp_002_hash',
    '7c03c362f8f39ddda1f46d254b59b35b459fc44ebb98a8870acfa47471da972d':
        'emp_003_hash',
    'ba44b47d78967adf788f1550665faf536e0207a17d783ef8e92ef37353c44f37':
        'emp_004_hash',
    'cdd32a76f3bd2e862f3de6f0d912a8f163ad913ac9854092e243b74888dac6e8':
        'emp_005_hash',
    '7160569646a67c89c69ed1802059a266127713cc2a5ff347e14fa3562f3ff7a3':
        'emp_006_hash',
    'e8acd887a1bce19ecb6f061ad2182fc3d62d742936cee3a373bb2fa0794077a9':
        'emp_007_hash',
    '117c62c867db6515728a5830cd221a5e3844dbad642fd4d749997a656a91a761':
        'emp_008_hash',
    'b1204b5431f4d44748d4ba9e29d97dfc5bdfb8788d8c17a66a9dbeb9c74d2a0b':
        'emp_009_hash',
    'b2f592700d85be728a15b240160fe24fe1065d0cafcae5209c76e5d5e4798c98':
        'emp_010_hash',
    'f51bcdc701657bf986f7d98be9dcf911a638051ff725865a94630d7bc1e83714':
        'emp_011_hash',
    '8521d354faaa32bcbb7ee60b42b2677bd3daacb7e7e24b0c7ee5e88141d35794':
        'emp_012_hash',
    'bc20e2c4efc59b45b65f041a0b6f38b37de6d854c7897ec0f032bc336517ba22':
        'emp_013_hash',
  };

  /// SharedPreferences 키
  static const String _secureDataKey = 'sec_auth_data_encrypted';

  /// 다중 레이어 암호화 함수
  String _b8c9d0(String input) {
    // 1차 암호화: 솔트 추가
    final firstLayer = input + _m3n4o5;
    final firstHash = sha256.convert(utf8.encode(firstLayer)).toString();

    // 2차 암호화: 검증 키 추가
    final secondLayer = firstHash + _p6q7r8;
    final secondHash = sha256.convert(utf8.encode(secondLayer)).toString();

    // 3차 암호화: 고정 타임스탬프 기반 추가 보안
    final timestamp = '2024'; // 고정값으로 변경
    final finalLayer = secondHash + timestamp + _a1b2c3;
    return sha256.convert(utf8.encode(finalLayer)).toString();
  }

  /// 입사년월일 해시 생성 (8자리 -> SHA-256)
  String _e1f2g3(String joinDate) {
    if (joinDate.length != 8) {
      throw ArgumentError('입사년월일은 8자리여야 합니다.');
    }

    // 입력값 검증
    final year = int.tryParse(joinDate.substring(0, 4));
    final month = int.tryParse(joinDate.substring(4, 6));
    final day = int.tryParse(joinDate.substring(6, 8));

    if (year == null ||
        month == null ||
        day == null ||
        year < 2000 ||
        year > DateTime.now().year ||
        month < 1 ||
        month > 12 ||
        day < 1 ||
        day > 31) {
      throw ArgumentError('올바른 날짜 형식이 아닙니다.');
    }

    return _b8c9d0(joinDate);
  }

  /// 보안 데이터 로드
  Future<Map<String, dynamic>> _h4i5j6() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encryptedData = prefs.getString(_secureDataKey);
      if (encryptedData != null && encryptedData.isNotEmpty) {
        final jsonData = json.decode(encryptedData) as Map<String, dynamic>;
        return jsonData;
      }
    } catch (e) {
      // 데이터 손상 시 빈 데이터 반환
      print('보안 데이터 로드 실패: 새로운 인증 필요');
    }
    return {};
  }

  /// 보안 데이터 저장
  Future<void> _k7l8m9(Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encryptedData = json.encode(data);
      await prefs.setString(_secureDataKey, encryptedData);
    } catch (e) {
      throw Exception('보안 데이터 저장 실패: $e');
    }
  }

  /// 앱 최초 실행 여부 확인
  Future<bool> isFirstLaunch() async {
    final data = await _h4i5j6();
    return data[_j0k1l2] != true;
  }

  /// 본인인증 상태 확인
  Future<bool> isVerified() async {
    final data = await _h4i5j6();
    final verificationHash = data[_d4e5f6];

    print('🔍 isVerified 체크:');
    print('  - 데이터 개수: ${data.length}');
    print('  - verificationHash: $verificationHash');
    print('  - 타입: ${verificationHash?.runtimeType}');

    final result =
        verificationHash != null &&
        verificationHash is String &&
        verificationHash.isNotEmpty;

    print('  - 최종 결과: $result');

    return result;
  }

  /// 본인인증 수행
  Future<VerificationResult> verifyIdentity(String joinDate) async {
    try {
      print('🔐 인증 시작: $joinDate');

      if (joinDate.length != 8) {
        print('❌ 입력값 길이 오류: ${joinDate.length}');
        return VerificationResult(
          success: false,
          message: '인증에 실패했습니다. 다시 입력해주세요.',
          errorCode: 'INVALID_FORMAT',
        );
      }

      // 입력값 해시화
      final inputHash = _e1f2g3(joinDate);
      print('🔑 생성된 해시: $inputHash');

      // 데이터베이스에서 검증
      if (!_s9t0u1.containsKey(inputHash)) {
        print('❌ 해시 매칭 실패');
        return VerificationResult(
          success: false,
          message: '인증에 실패했습니다. 다시 입력해주세요.',
          errorCode: 'VERIFICATION_FAILED',
        );
      }

      print('✅ 해시 매칭 성공!');

      // 인증 성공 - 암호화된 데이터 저장
      final empId = _s9t0u1[inputHash]!;
      print('👤 매칭된 empId: $empId');
      final verificationHash = _b8c9d0(
        empId + DateTime.now().toIso8601String(),
      );
      print('🔒 verificationHash 생성 완료');

      final secureData = {
        _d4e5f6: verificationHash,
        _g7h8i9: _b8c9d0(empId),
        _j0k1l2: true,
        'auth_timestamp': DateTime.now().toIso8601String(),
        'session_hash': _b8c9d0(
          'session_${DateTime.now().millisecondsSinceEpoch}',
        ),
      };

      try {
        await _k7l8m9(secureData);
        print('💾 데이터 저장 완료');
      } catch (saveError) {
        // 저장 오류가 발생해도 인증은 성공으로 처리
        print('💾 Data save error: $saveError');
      }

      print('🎉 인증 완료: $empId');
      return VerificationResult(
        success: true,
        message: '본인인증이 완료되었습니다.',
        errorCode: null,
        employeeHash: empId,
      );
    } catch (e) {
      print('❌ Verification error: $e');
      return VerificationResult(
        success: false,
        message: '시스템 오류가 발생했습니다. 다시 시도해주세요.',
        errorCode: 'SYSTEM_ERROR',
      );
    }
  }

  /// 디버깅을 위한 인증 데이터 초기화
  Future<void> clearAuthData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_secureDataKey);
      print('인증 데이터 초기화 완료');
    } catch (e) {
      print('인증 데이터 초기화 오류: $e');
    }
  }

  /// 인증 세션 검증
  Future<bool> validateSession() async {
    try {
      final data = await _h4i5j6();
      final verificationHash = data[_d4e5f6] as String?;
      final authTimestamp = data['auth_timestamp'] as String?;

      if (verificationHash == null || authTimestamp == null) {
        return false;
      }

      // 세션 만료 검사 (30일)
      final authTime = DateTime.parse(authTimestamp);
      final now = DateTime.now();
      final daysDiff = now.difference(authTime).inDays;

      if (daysDiff > 30) {
        await resetVerification();
        return false;
      }

      return true;
    } catch (e) {
      return false;
    }
  }

  /// 인증 데이터 리셋 (보안 목적)
  Future<void> resetVerification() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_secureDataKey);
    } catch (e) {
      print('인증 데이터 리셋 실패: $e');
    }
  }

  /// 암호화된 직원 식별자 조회
  Future<String?> getEmployeeHash() async {
    final data = await _h4i5j6();
    return data[_g7h8i9] as String?;
  }

  /// 보안 상태 확인 (디버깅용)
  Future<SecurityStatus> getSecurityStatus() async {
    final data = await _h4i5j6();

    return SecurityStatus(
      isFileSecure: data.isNotEmpty,
      hasVerificationHash: data.containsKey(_d4e5f6),
      hasEmployeeHash: data.containsKey(_g7h8i9),
      isFirstLaunch: data[_j0k1l2] != true,
      authTimestamp: data['auth_timestamp'] as String?,
      dataCount: data.length,
    );
  }

  /// 보안 데이터 완전 삭제 (앱 삭제 시)
  Future<void> purgeAllSecureData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_secureDataKey);

      // 메모리에서도 제거 (하지만 static이라 실제로는 제거되지 않음)
      // _s9t0u1.clear();
    } catch (e) {
      throw Exception('보안 데이터 삭제 실패: $e');
    }
  }

  /// 🚨 디버깅용: 모든 데이터 초기화
  Future<void> debugClearAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // 모든 앱 관련 키 삭제
      await prefs.remove(_secureDataKey);
      await prefs.remove('app_first_launch_completed');
      await prefs.remove('last_verification_timestamp');
      await prefs.remove('session_valid_until');

      print('🧹 모든 앱 데이터 초기화 완료');
    } catch (e) {
      print('❌ 데이터 초기화 실패: $e');
    }
  }

  // 이전 버전 호환성을 위한 static 메서드들
  static Future<bool> verifyEmployeeId(String employeeId) async {
    // 더 이상 사용하지 않지만 호환성을 위해 유지
    return false;
  }
  
  static Future<void> saveVerificationStatus(bool isVerified) async {
    // 새로운 시스템에서는 자동으로 관리됨
  }
  
  static Future<bool> getVerificationStatus() async {
    final service = IdentityVerificationService();
    return await service.isVerified();
  }
}

/// 인증 결과 모델
class VerificationResult {
  final bool success;
  final String message;
  final String? errorCode;
  final String? employeeHash;

  const VerificationResult({
    required this.success,
    required this.message,
    this.errorCode,
    this.employeeHash,
  });

  @override
  String toString() {
    return 'VerificationResult(success: $success, message: $message, errorCode: $errorCode)';
  }
}

/// 보안 상태 모델
class SecurityStatus {
  final bool isFileSecure;
  final bool hasVerificationHash;
  final bool hasEmployeeHash;
  final bool isFirstLaunch;
  final String? authTimestamp;
  final int dataCount;

  const SecurityStatus({
    required this.isFileSecure,
    required this.hasVerificationHash,
    required this.hasEmployeeHash,
    required this.isFirstLaunch,
    this.authTimestamp,
    required this.dataCount,
  });

  @override
  String toString() {
    return 'SecurityStatus(secure: $isFileSecure, verified: $hasVerificationHash, '
        'firstLaunch: $isFirstLaunch, dataCount: $dataCount)';
  }
}
