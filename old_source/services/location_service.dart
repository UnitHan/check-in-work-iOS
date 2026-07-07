import 'package:geolocator/geolocator.dart';
import 'dart:async';
import 'dart:developer' as developer;

class LocationService {
  static const double _officeLatitude = 37.561912034452845; // LG유플러스 마곡사옥의 위도
  static const double _officeLongitude = 126.8344745663847; // LG유플러스 마곡사옥의 경도
  static const double _officeRadius = 50.0; // 출근체크 반경 50미터

  StreamSubscription<Position>? _positionStream;
  Function(bool)? onLocationChanged;

  Future<void> initialize() async {
    // 위치 서비스 초기화
  }

  Future<bool> requestPermissions() async {
    try {
      // 위치 서비스 활성화 확인
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        developer.log('위치 서비스가 비활성화되어 있습니다.');
        // 위치 서비스 설정으로 이동하도록 요청
        await Geolocator.openLocationSettings();
        return false;
      }

      // 현재 권한 상태 확인
      LocationPermission permission = await Geolocator.checkPermission();
      developer.log('현재 위치 권한 상태: $permission');

      if (permission == LocationPermission.denied) {
        // 권한 요청
        developer.log('위치 권한을 요청합니다...');
        permission = await Geolocator.requestPermission();
        developer.log('권한 요청 결과: $permission');

        if (permission == LocationPermission.denied) {
          developer.log('위치 권한이 거부되었습니다.');
          return false;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        developer.log('위치 권한이 영구적으로 거부되었습니다. 설정에서 직접 허용해주세요.');
        // 앱 설정으로 이동하도록 요청
        await Geolocator.openAppSettings();
        return false;
      }

      developer.log('위치 권한이 허용되었습니다.');
      return permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always;
    } catch (e) {
      developer.log('권한 요청 중 오류 발생: $e');
      return false;
    }
  }

  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  Future<Position> getCurrentPosition() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('위치 서비스가 비활성화되어 있습니다.');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('위치 권한이 거부되었습니다.');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception('위치 권한이 영구적으로 거부되었습니다.');
      }

      // 메모리 및 배터리 최적화된 위치 설정
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high, // best에서 high로 (배터리 절약)
        timeLimit: const Duration(seconds: 8), // 타임아웃 단축 (응답성 개선)
        forceAndroidLocationManager: false, // 구글 서비스 사용 (정확도 향상)
      );

      return position;
    } catch (e) {
      developer.log('현재 위치를 가져오는 중 오류 발생: $e');
      rethrow;
    }
  }

  bool isWithinOfficeRadius(Position currentPosition) {
    double distance = Geolocator.distanceBetween(
      _officeLatitude,
      _officeLongitude,
      currentPosition.latitude,
      currentPosition.longitude,
    );

    developer.log(
      '회사와의 거리: ${distance.toStringAsFixed(2)}m (기준: ${_officeRadius}m)',
    );
    return distance <= _officeRadius;
  }

  void startLocationTracking() {
    // 메모리 및 배터리 최적화된 위치 추적 설정
    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.medium, // high에서 medium으로 (배터리 절약)
      distanceFilter: 15, // 15미터로 증가 (더 큰 배터리 절약)
      timeLimit: Duration(seconds: 20), // 타임아웃 단축 (응답성 개선)
    );

    _positionStream =
        Geolocator.getPositionStream(locationSettings: locationSettings).listen(
          (Position position) {
            bool isInOffice = isWithinOfficeRadius(position);
            developer.log(
              '📍 위치 업데이트: 회사 반경 내 = $isInOffice, 정확도: ${position.accuracy}m',
            );
            onLocationChanged?.call(isInOffice);
          },
          onError: (error) {
            developer.log('❌ 위치 스트림 오류: $error');
          },
          cancelOnError: false, // 오류 발생해도 스트림 유지
        );

    developer.log('✅ 위치 추적 시작 - 배터리 최적화 설정 적용');
  }

  void stopLocationTracking() {
    _positionStream?.cancel();
    _positionStream = null;
    developer.log('🔴 위치 추적 정지');
  }

  Future<double> distanceToOffice(Position currentPosition) async {
    return Geolocator.distanceBetween(
      _officeLatitude,
      _officeLongitude,
      currentPosition.latitude,
      currentPosition.longitude,
    );
  }

  // 현재 위치가 회사 반경 내에 있는지 확인하는 메서드 추가
  Future<bool> checkIfInOffice() async {
    try {
      Position position = await getCurrentPosition();
      return isWithinOfficeRadius(position);
    } catch (e) {
      developer.log('회사 반경 체크 중 오류: $e');
      return false;
    }
  }
}
