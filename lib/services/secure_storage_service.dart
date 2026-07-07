import 'dart:io';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

class SecureStorageService {
  static const String _configFileName = 'app_config.dat';
  static const String _naverMapKeyField = 'naver_map_key';

  // 앱 전용 암호화 키 (실제 배포 시에는 더 복잡한 키 생성 로직 사용)
  static const String _encryptionSalt = 'AttendanceApp2024SecureKey';

  /// 앱 전용 설정 디렉토리 경로 가져오기
  static Future<String> _getConfigDirectory() async {
    final Directory appDocDir = await getApplicationDocumentsDirectory();
    final String configPath = '${appDocDir.path}/AttendanceAppConfig';

    // 디렉토리가 없으면 생성
    final Directory configDir = Directory(configPath);
    if (!await configDir.exists()) {
      await configDir.create(recursive: true);
    }

    return configPath;
  }

  /// 설정 파일 경로 가져오기
  static Future<String> _getConfigFilePath() async {
    final String configDir = await _getConfigDirectory();
    return '$configDir/$_configFileName';
  }

  /// 문자열을 SHA-256으로 암호화
  static String _encryptString(String input) {
    final bytes = utf8.encode(input + _encryptionSalt);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// 설정 파일에서 데이터 읽기
  static Future<Map<String, dynamic>> _readConfig() async {
    try {
      final String filePath = await _getConfigFilePath();
      final File configFile = File(filePath);

      if (!await configFile.exists()) {
        return {};
      }

      final String content = await configFile.readAsString();
      if (content.isEmpty) {
        return {};
      }

      return json.decode(content) as Map<String, dynamic>;
    } catch (e) {
      print('설정 파일 읽기 오류: $e');
      return {};
    }
  }

  /// 설정 파일에 데이터 저장
  static Future<void> _writeConfig(Map<String, dynamic> config) async {
    try {
      final String filePath = await _getConfigFilePath();
      final File configFile = File(filePath);

      final String jsonContent = json.encode(config);
      await configFile.writeAsString(jsonContent);

      print('설정 저장 완료: $filePath');
    } catch (e) {
      print('설정 파일 저장 오류: $e');
      throw Exception('설정을 저장할 수 없습니다: $e');
    }
  }

  /// 네이버 지도 API 키 저장
  static Future<void> saveNaverMapKey(String clientId) async {
    if (clientId.trim().isEmpty) {
      throw ArgumentError('Client ID가 비어있습니다');
    }

    final Map<String, dynamic> config = await _readConfig();

    // SHA-256으로 암호화하여 저장
    config[_naverMapKeyField] = _encryptString(clientId.trim());

    await _writeConfig(config);
  }

  /// 네이버 지도 API 키 존재 여부 확인
  static Future<bool> hasNaverMapKey() async {
    final Map<String, dynamic> config = await _readConfig();
    return config.containsKey(_naverMapKeyField) &&
        config[_naverMapKeyField] != null &&
        config[_naverMapKeyField].toString().isNotEmpty;
  }

  /// 네이버 지도 API 키 가져오기 (암호화된 상태)
  static Future<String?> getNaverMapKey() async {
    final Map<String, dynamic> config = await _readConfig();
    return config[_naverMapKeyField] as String?;
  }

  /// 네이버 지도 API 키 삭제
  static Future<void> deleteNaverMapKey() async {
    final Map<String, dynamic> config = await _readConfig();
    config.remove(_naverMapKeyField);
    await _writeConfig(config);
  }

  /// 입력된 키와 저장된 키 비교 (로그인 검증용)
  static Future<bool> verifyNaverMapKey(String inputKey) async {
    final String? storedKey = await getNaverMapKey();
    if (storedKey == null) return false;

    final String encryptedInput = _encryptString(inputKey.trim());
    return encryptedInput == storedKey;
  }

  /// 모든 설정 삭제 (앱 초기화용)
  static Future<void> clearAllConfig() async {
    try {
      final String filePath = await _getConfigFilePath();
      final File configFile = File(filePath);

      if (await configFile.exists()) {
        await configFile.delete();
        print('모든 설정이 삭제되었습니다');
      }
    } catch (e) {
      print('설정 삭제 오류: $e');
      throw Exception('설정을 삭제할 수 없습니다: $e');
    }
  }

  /// 설정 파일 상태 정보 가져오기 (디버그용)
  static Future<Map<String, dynamic>> getConfigInfo() async {
    try {
      final String configDir = await _getConfigDirectory();
      final String filePath = await _getConfigFilePath();
      final File configFile = File(filePath);

      return {
        'configDirectory': configDir,
        'configFilePath': filePath,
        'fileExists': await configFile.exists(),
        'fileSize': await configFile.exists() ? await configFile.length() : 0,
        'hasNaverMapKey': await hasNaverMapKey(),
      };
    } catch (e) {
      return {'error': e.toString()};
    }
  }
}
