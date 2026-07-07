import 'package:geolocator/geolocator.dart';
import 'dart:async';
import 'dart:io';
import 'dart:developer' as developer;
import 'package:device_info_plus/device_info_plus.dart';

class LocationService {
  // 사무실 좌표와 반경 (가산디지털단지 - QA Bulls)
  static const double _officeLat = 37.5619;
  static const double _officeLng = 126.8345;
  
  // iOS 버전별 동적 반경 설정
  double _officeRadius = 50.0; // 기본값: 50미터 (iOS 17+용)

  StreamSubscription<Position>? _positionStream;
  Function(bool)? onLocationChanged;

  // iOS 버전별 GPS 설정 캐시
  LocationAccuracy? _cachedAccuracy;
  Duration? _cachedTimeout;

  // 권한 요청 중복 방지 플래그
  static bool _isRequestingPermission = false;
  static bool _isGettingPosition = false;

  // 위치 정확도 향상을 위한 필터링 변수
  final List<Position> _recentPositions = [];
  static const int _maxRecentPositions = 5; // 최근 5개 위치 저장
  static const double _maxAccuracyThreshold = 20.0; // 20m 이내 정확도만 사용

  // 현재 설정된 사무실 반경 반환
  double get currentOfficeRadius => _officeRadius;

  Future<void> initialize() async {
    // 위치 서비스 초기화
    await _initializeLocationSettings();
  }

  /// iOS 버전별 위치 설정 초기화
  Future<void> _initializeLocationSettings() async {
    if (Platform.isIOS) {
      try {
        DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
        IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
        
        // iOS 버전 파싱 (예: "16.7.10" -> 16.7)
        List<String> versionParts = iosInfo.systemVersion.split('.');
        double iosVersion = double.parse('${versionParts[0]}.${versionParts.length > 1 ? versionParts[1] : 0}');
        
        developer.log('🍎 iOS 버전 감지: ${iosInfo.systemVersion} (파싱: $iosVersion)');
        
        if (iosVersion <= 16.7) {
          // iOS 16.7 이하: 보수적 설정 + 넓은 반경 (iPhone 8, SE 등)
          _cachedAccuracy = LocationAccuracy.bestForNavigation;
          _cachedTimeout = const Duration(seconds: 30);
          _officeRadius = 70.0; // 70미터 반경 (GPS 정확도 한계 고려)
          developer.log('📱 iOS 16.7 이하 감지 → GPS 설정 + 70m 반경 적용');
        } else {
          // iOS 17+ : 고성능 설정 + 정밀 반경
          _cachedAccuracy = LocationAccuracy.bestForNavigation;
          _cachedTimeout = const Duration(seconds: 25);
          _officeRadius = 50.0; // 50미터 반경 (고정밀 GPS)
          developer.log('📱 iOS 17+ 감지 → 고성능 GPS 설정 + 50m 반경 적용');
        }
        
      } catch (e) {
        developer.log('⚠️ iOS 버전 감지 실패, 기본값 사용: $e');
        _cachedAccuracy = LocationAccuracy.high;
        _cachedTimeout = const Duration(seconds: 20);
      }
    } else {
      // Android 기본 설정
      _cachedAccuracy = LocationAccuracy.high;
      _cachedTimeout = const Duration(seconds: 15);
    }
  }

  Future<bool> requestPermissions() async {
    try {
      // 위치 서비스 활성화 확인
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        developer.log('위치 서비스가 비활성화되어 있습니다.');
        return false;
      }

      // 현재 권한 상태 확인
      LocationPermission permission = await Geolocator.checkPermission();
      developer.log('📍 현재 위치 권한 상태: $permission');

      if (permission == LocationPermission.denied) {
        // 이미 요청 중이면 대기
        if (_isRequestingPermission) {
          developer.log('⏳ 이미 권한 요청 진행 중, 대기...');
          return false;
        }

        _isRequestingPermission = true;
        
        // 권한 요청 (iOS에서는 Info.plist 설정이 필요)
        developer.log('🔐 위치 권한을 요청합니다...');
        permission = await Geolocator.requestPermission();
        developer.log('✅ 권한 요청 결과: $permission');

        _isRequestingPermission = false;

        if (permission == LocationPermission.denied) {
          developer.log('❌ 위치 권한이 거부되었습니다.');
          return false;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        developer.log('❌ 위치 권한이 영구적으로 거부되었습니다. 설정에서 직접 허용해주세요.');
        return false;
      }

      if (permission == LocationPermission.unableToDetermine) {
        developer.log('⚠️ 위치 권한 상태를 확인할 수 없습니다 (iOS 시뮬레이터에서 일반적)');
        // 시뮬레이터에서는 권한이 있다고 가정
        return true;
      }

      bool hasPermission = permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always;
      
      developer.log('✅ 권한 체크 완료: $hasPermission');
      return hasPermission;
    } catch (e) {
      developer.log('❌ 권한 요청 중 오류 발생: $e');
      _isRequestingPermission = false;  // 오류 시에도 플래그 리셋
      // iOS 시뮬레이터에서는 오류가 발생할 수 있으므로 true 반환
      return true;
    }
  }

  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  Future<Position> getCurrentPosition() async {
    // 중복 호출 방지
    if (_isGettingPosition) {
      developer.log('⏳ 이미 위치 요청 진행 중, 대기...');
      while (_isGettingPosition) {
        await Future.delayed(const Duration(milliseconds: 100));
      }
      // 최근 위치가 있으면 반환
      if (_recentPositions.isNotEmpty) {
        return _recentPositions.last;
      }
    }

    _isGettingPosition = true;

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _isGettingPosition = false;
        throw Exception('위치 서비스가 비활성화되어 있습니다.');
      }

      // 권한 체크는 별도 메서드 사용 (중복 방지)
      bool hasPermission = await requestPermissions();
      if (!hasPermission) {
        _isGettingPosition = false;
        throw Exception('위치 권한이 없습니다.');
      }

      // 정확도 향상을 위한 여러 번 측위 시도
      Position? bestPosition;
      double bestAccuracy = double.infinity;

      for (int attempt = 1; attempt <= 3; attempt++) {
        try {
          Position position = await Geolocator.getCurrentPosition(
            desiredAccuracy: _cachedAccuracy ?? LocationAccuracy.bestForNavigation,
            timeLimit: _cachedTimeout ?? const Duration(seconds: 30),
            forceAndroidLocationManager: false,
          );

          developer.log('📍 GPS 시도 $attempt: 정확도 ${position.accuracy.toStringAsFixed(1)}m');

          // 정확도가 임계값보다 좋으면 사용
          if (position.accuracy <= _maxAccuracyThreshold) {
            _addToRecentPositions(position);
            
            if (position.accuracy < bestAccuracy) {
              bestPosition = position;
              bestAccuracy = position.accuracy;
            }

            // 정확도가 충분히 좋으면 즉시 반환
            if (position.accuracy <= 10.0) {
              developer.log('✅ 높은 정확도 달성: ${position.accuracy.toStringAsFixed(1)}m');
              _isGettingPosition = false;
              return position;
            }
          }

          // 마지막 시도가 아니면 잠시 대기
          if (attempt < 3) {
            await Future.delayed(const Duration(seconds: 2));
          }

        } catch (e) {
          developer.log('⚠️ GPS 시도 $attempt 실패: $e');
          if (attempt == 3) rethrow;
        }
      }

      // 최적의 위치가 있으면 반환, 없으면 평균 위치 계산
      if (bestPosition != null) {
        developer.log('✅ 최적 위치 반환: 정확도 ${bestAccuracy.toStringAsFixed(1)}m');
        _isGettingPosition = false;
        return bestPosition;
      }

      // 평균 위치 계산 (백업 옵션)
      Position result = _getAveragePosition() ?? await Geolocator.getCurrentPosition();
      _isGettingPosition = false;
      return result;
    } catch (e) {
      developer.log('현재 위치를 가져오는 중 오류 발생: $e');
      _isGettingPosition = false;
      rethrow;
    }
  }

  bool isWithinOfficeRadius(Position currentPosition) {
    double distance = Geolocator.distanceBetween(
      _officeLat,
      _officeLng,
      currentPosition.latitude,
      currentPosition.longitude,
    );

    developer.log(
      '회사와의 거리: ${distance.toStringAsFixed(2)}m (기준: ${_officeRadius}m)',
    );
    return distance <= _officeRadius;
  }

  void startLocationTracking() {
    // 고정밀 위치 추적 설정
    LocationSettings locationSettings = LocationSettings(
      accuracy: _cachedAccuracy ?? LocationAccuracy.bestForNavigation,
      distanceFilter: 5, // 5미터 간격으로 더 세밀한 업데이트
      timeLimit: _cachedTimeout ?? const Duration(seconds: 30),
    );

    _positionStream =
        Geolocator.getPositionStream(locationSettings: locationSettings).listen(
          (Position position) {
            // 정확도 필터링 적용
            if (position.accuracy <= _maxAccuracyThreshold) {
              _addToRecentPositions(position);
              
              // 평균 위치로 더 정확한 판단
              Position? avgPosition = _getAveragePosition();
              Position finalPosition = avgPosition ?? position;
              
              bool isInOffice = isWithinOfficeRadius(finalPosition);
              developer.log(
                '📍 위치 업데이트: 회사 반경 내 = $isInOffice, 정확도: ${position.accuracy.toStringAsFixed(1)}m → 필터링됨',
              );
              onLocationChanged?.call(isInOffice);
            } else {
              developer.log(
                '⚠️ 낮은 정확도로 인한 위치 무시: ${position.accuracy.toStringAsFixed(1)}m (임계값: ${_maxAccuracyThreshold}m)',
              );
            }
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
      _officeLat,
      _officeLng,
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

  /// 최근 위치 데이터 관리
  void _addToRecentPositions(Position position) {
    _recentPositions.add(position);
    if (_recentPositions.length > _maxRecentPositions) {
      _recentPositions.removeAt(0); // 가장 오래된 데이터 제거
    }
  }

  /// 최근 위치들의 평균 계산 (이상치 제거 포함)
  Position? _getAveragePosition() {
    if (_recentPositions.isEmpty) return null;

    // 정확도가 좋은 위치들만 필터링
    List<Position> goodPositions = _recentPositions
        .where((pos) => pos.accuracy <= _maxAccuracyThreshold)
        .toList();

    if (goodPositions.isEmpty) return null;

    // 평균 위도, 경도 계산
    double avgLat = goodPositions
        .map((pos) => pos.latitude)
        .reduce((a, b) => a + b) / goodPositions.length;

    double avgLng = goodPositions
        .map((pos) => pos.longitude)
        .reduce((a, b) => a + b) / goodPositions.length;

    // 가장 좋은 정확도 선택
    double bestAccuracy = goodPositions
        .map((pos) => pos.accuracy)
        .reduce((a, b) => a < b ? a : b);

    developer.log('📊 평균 위치 계산: ${goodPositions.length}개 샘플, 정확도: ${bestAccuracy.toStringAsFixed(1)}m');

    // 평균값으로 새 Position 생성 (최신 위치의 다른 속성 활용)
    Position latest = goodPositions.last;
    return Position(
      latitude: avgLat,
      longitude: avgLng,
      timestamp: latest.timestamp,
      accuracy: bestAccuracy,
      altitude: latest.altitude,
      altitudeAccuracy: latest.altitudeAccuracy,
      heading: latest.heading,
      headingAccuracy: latest.headingAccuracy,
      speed: latest.speed,
      speedAccuracy: latest.speedAccuracy,
    );
  }
}
