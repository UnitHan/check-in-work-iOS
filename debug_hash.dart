import 'dart:convert';
import 'package:crypto/crypto.dart';

String generateTestHash(String joinDate) {
  const salt1 = 'attendance_security_salt_v2';
  const salt2 = 'hash_validation_key_2024';
  const salt3 = 'emp_auth_hash_key_2024';

  // 1차 암호화
  final firstLayer = joinDate + salt1;
  final firstHash = sha256.convert(utf8.encode(firstLayer)).toString();

  // 2차 암호화
  final secondLayer = firstHash + salt2;
  final secondHash = sha256.convert(utf8.encode(secondLayer)).toString();

  // 3차 암호화
  final finalLayer = secondHash + '2024' + salt3;
  return sha256.convert(utf8.encode(finalLayer)).toString();
}

void main() {
  print('Testing 20060801 hash generation:');

  try {
    final hash = generateTestHash('20060801');
    print('Generated hash: $hash');

    // 데이터베이스에서 확인
    final database = {
      'b8a060c3b8255943198921ccde5395a6b7bd8f88741549d9b48ddc92c7b1716e':
          'emp_001_hash',
      '651157200ba691b79ac61420e0b748c69f03dd6a81e69f05dcb4e3d2a5f17f52':
          'emp_002_hash',
    };

    if (database.containsKey(hash)) {
      print('✓ Hash found in database: ${database[hash]}');
    } else {
      print('✗ Hash NOT found in database');
      print(
        'Expected: 651157200ba691b79ac61420e0b748c69f03dd6a81e69f05dcb4e3d2a5f17f52',
      );
      print('Got:      $hash');
    }
  } catch (e) {
    print('Error: $e');
  }
}
