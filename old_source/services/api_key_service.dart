import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';

class ApiKeyService {
  static const String _clientIdKey = 'naver_client_id';
  static const String _clientSecretKey = 'naver_client_secret';
  static const String _encryptionSalt = 'attendance_app_salt_2024';

  /// 파일 경로 생성
  Future<String> get _localPath async {
    final directory = await getApplicationSupportDirectory();
    return directory.path;
  }

  /// API 키 파일 경로
  Future<File> get _apiKeyFile async {
    final path = await _localPath;
    return File('$path/secure_api_keys.json');
  }

  /// 암호화 헬퍼
  String _encrypt(String value) {
    final bytes = utf8.encode(value + _encryptionSalt);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// API 키 데이터 로드
  Future<Map<String, String>> _loadApiKeyData() async {
    try {
      final file = await _apiKeyFile;
      if (await file.exists()) {
        final contents = await file.readAsString();
        final jsonData = json.decode(contents) as Map<String, dynamic>;
        return Map<String, String>.from(jsonData);
      }
    } catch (e) {
      // 파일이 없거나 손상된 경우 빈 맵 반환
      print('API 키 데이터 로드 실패: $e');
    }
    return {};
  }

  /// API 키 데이터 저장
  Future<void> _saveApiKeyData(Map<String, String> data) async {
    try {
      final file = await _apiKeyFile;
      await file.writeAsString(json.encode(data));
    } catch (e) {
      throw Exception('API 키 저장 실패: $e');
    }
  }

  /// Client ID 저장
  Future<void> saveClientId(String clientId) async {
    if (clientId.trim().isEmpty) {
      throw ArgumentError('Client ID는 비어있을 수 없습니다.');
    }

    final data = await _loadApiKeyData();
    data[_clientIdKey] = _encrypt(clientId.trim());
    await _saveApiKeyData(data);
  }

  /// Client Secret 저장
  Future<void> saveClientSecret(String clientSecret) async {
    if (clientSecret.trim().isEmpty) {
      throw ArgumentError('Client Secret은 비어있을 수 없습니다.');
    }

    final data = await _loadApiKeyData();
    data[_clientSecretKey] = _encrypt(clientSecret.trim());
    await _saveApiKeyData(data);
  }

  /// Client ID 가져오기 (암호화된 값 반환)
  Future<String?> getClientId() async {
    final data = await _loadApiKeyData();
    return data[_clientIdKey];
  }

  /// Client Secret 가져오기 (암호화된 값 반환)
  Future<String?> getClientSecret() async {
    final data = await _loadApiKeyData();
    return data[_clientSecretKey];
  }

  /// Client ID 존재 여부 확인
  Future<bool> hasClientId() async {
    final clientId = await getClientId();
    return clientId != null && clientId.isNotEmpty;
  }

  /// Client Secret 존재 여부 확인
  Future<bool> hasClientSecret() async {
    final clientSecret = await getClientSecret();
    return clientSecret != null && clientSecret.isNotEmpty;
  }

  /// 모든 API 키 존재 여부 확인
  Future<bool> hasAllKeys() async {
    return await hasClientId() && await hasClientSecret();
  }

  /// 특정 키 삭제
  Future<void> deleteClientId() async {
    final data = await _loadApiKeyData();
    data.remove(_clientIdKey);
    await _saveApiKeyData(data);
  }

  Future<void> deleteClientSecret() async {
    final data = await _loadApiKeyData();
    data.remove(_clientSecretKey);
    await _saveApiKeyData(data);
  }

  /// 모든 API 키 삭제
  Future<void> deleteAllKeys() async {
    try {
      final file = await _apiKeyFile;
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      throw Exception('API 키 삭제 실패: $e');
    }
  }

  /// API 키 검증 (형식 확인)
  bool validateClientId(String clientId) {
    if (clientId.trim().isEmpty) return false;

    // 네이버 Client ID는 일반적으로 영문자, 숫자, 언더스코어로 구성
    final regex = RegExp(r'^[a-zA-Z0-9_]{10,50}$');
    return regex.hasMatch(clientId.trim());
  }

  bool validateClientSecret(String clientSecret) {
    if (clientSecret.trim().isEmpty) return false;

    // 네이버 Client Secret은 일반적으로 영문자, 숫자로 구성
    final regex = RegExp(r'^[a-zA-Z0-9]{10,50}$');
    return regex.hasMatch(clientSecret.trim());
  }

  /// 개발용: 암호화된 값 확인 (디버깅용)
  Future<void> debugPrintEncryptedValues() async {
    final data = await _loadApiKeyData();
    print('=== API 키 디버그 정보 ===');
    print('Client ID (암호화): ${data[_clientIdKey]}');
    print('Client Secret (암호화): ${data[_clientSecretKey]}');
    print('========================');
  }

  /// 키 마이그레이션 (필요시 향후 사용)
  Future<void> migrateKeysIfNeeded() async {
    // 향후 API 키 형식 변경 시 마이그레이션 로직 구현
    // 현재는 빈 구현
  }

  /// API 키 파일 상태 확인
  Future<Map<String, dynamic>> getKeyFileStatus() async {
    try {
      final file = await _apiKeyFile;
      final exists = await file.exists();

      if (!exists) {
        return {'exists': false, 'size': 0, 'path': file.path, 'keys_count': 0};
      }

      final stat = await file.stat();
      final data = await _loadApiKeyData();

      return {
        'exists': true,
        'size': stat.size,
        'path': file.path,
        'keys_count': data.length,
        'last_modified': stat.modified.toIso8601String(),
      };
    } catch (e) {
      return {'exists': false, 'error': e.toString()};
    }
  }
}
