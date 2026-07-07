import 'package:flutter/material.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import '../providers/attendance_provider.dart';
import '../providers/realtime_tracking_provider.dart';
import '../providers/address_provider.dart';
import '../services/location_service.dart';
import '../widgets/attendance_buttons.dart';
import '../widgets/realtime_tracking_button.dart';
import '../utils/format_utils.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  NaverMapController? mapController;
  final LocationService _locationService = LocationService();
  Position? _currentPosition;
  double? _distanceToOffice;
  bool _isFirstLocationLoad = true;
  Timer? _locationTimer; // Timer 추가

  // Back 키 2회 누름으로 종료 처리
  DateTime? _lastBackPressTime;

  // LG유플러스 마곡사옥 위치
  static const double _companyLat = 37.561912034452845;
  static const double _companyLng = 126.8344745663847;

  @override
  void initState() {
    super.initState();
    // 앱 시작 즉시 권한 요청 및 초기화
    _initializeServices();
    _startLocationTracking(); // Timer 기반 위치 추적 시작
  }

  void _initializeServices() async {
    try {
      print('🚀 앱 초기화 시작 - 필수 권한 요청');

      // 1. 알림 권한 필수 요청
      final notificationStatus = await Permission.notification.request();
      if (notificationStatus != PermissionStatus.granted) {
        print('❌ 알림 권한이 필요합니다');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('알림 권한이 필요합니다. 설정에서 허용해주세요.')),
          );
        }
      }

      // 2. 위치 서비스 활성화 확인
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print('❌ 위치 서비스가 비활성화됨');
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('위치 서비스를 활성화해주세요.')));
        }
        return;
      }

      // 3. 위치 권한 상태 확인 (매니페스트에 의해 이미 요청됨)
      LocationPermission permission = await Geolocator.checkPermission();
      print('📍 현재 위치 권한 상태: $permission');

      // 권한이 거부된 경우에만 추가 요청
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        print('📍 추가 권한 요청 결과: $permission');
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        print('❌ 위치 권한 필요 - 매니페스트 설정을 확인하세요');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('위치 권한이 필요합니다. 앱을 재설치하거나 설정에서 권한을 허용해주세요.'),
              duration: Duration(seconds: 5),
            ),
          );
        }
        // 권한이 없어도 앱은 계속 실행 (매니페스트에서 처리됨)
      }

      print('✅ 권한 체크 완료');
      await _locationService.initialize();

      // Provider 상태 로드 대기 (약간의 지연)
      await Future.delayed(const Duration(milliseconds: 100));

      // 권한이 있는 경우에만 첫 위치 로드 (실시간 상태와 무관하게)
      LocationPermission currentPermission = await Geolocator.checkPermission();
      if (currentPermission == LocationPermission.whileInUse ||
          currentPermission == LocationPermission.always) {
        print('📍 위치 권한 확인됨 - 첫 위치 로드 시작 (실시간 상태 무관)');
        // 첫 위치는 강제로 로드
        _isFirstLocationLoad = true;
        await _getCurrentLocation();
      } else {
        print('❌ 위치 권한 없음 - 첫 위치 로드 건너뜀');
      }

      _locationService.onLocationChanged = (isAtOffice) {
        final attendanceProvider = Provider.of<AttendanceProvider>(
          context,
          listen: false,
        );

        attendanceProvider.updateLocationStatus(isAtOffice);

        if (mounted) {
          _getCurrentLocation();

          // 실시간 추적이 ON인 경우 카메라를 현재 위치로 이동
          final trackingProvider = Provider.of<RealtimeTrackingProvider>(
            context,
            listen: false,
          );
          if (trackingProvider.isRealtimeEnabled) {
            _moveCameraToCurrentLocation();
            print('📱 실시간 추적 중 - 카메라가 현재 위치를 따라 이동');
          }
        }
      };

      print('LocationService 초기화 완료');
    } catch (e) {
      print('❌ 초기화 중 오류 발생: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('초기화 중 오류가 발생했습니다: $e')));
      }
    }
  }

  void _startLocationTracking() {
    _getCurrentLocation();
    _locationTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      final realtimeProvider = Provider.of<RealtimeTrackingProvider>(
        context,
        listen: false,
      );

      // 실시간 추적이 ON일 때만 위치 업데이트
      if (realtimeProvider.isRealtimeEnabled) {
        _getCurrentLocation();
      }
    });
  }

  Future<void> _getCurrentLocation() async {
    try {
      final realtimeProvider = Provider.of<RealtimeTrackingProvider>(
        context,
        listen: false,
      );

      // 첫 위치 로드는 항상 실행, Timer 호출 시에만 실시간 상태 체크
      bool isTimerCall = !_isFirstLocationLoad;
      if (isTimerCall && !realtimeProvider.isRealtimeEnabled) {
        print('⏸️ 실시간 추적 OFF - 위치 업데이트 건너뜀');
        return;
      }

      print('📍 위치 정보 가져오기 시작 ${_isFirstLocationLoad ? "(첫 로드)" : "(실시간 추적)"}');

      final position = await _locationService.getCurrentPosition();
      final distance = await _locationService.distanceToOffice(position);
      final isAtOffice = _locationService.isWithinOfficeRadius(position);

      setState(() {
        _currentPosition = position;
        _distanceToOffice = distance;
      });

      if (mounted) {
        final attendanceProvider = Provider.of<AttendanceProvider>(
          context,
          listen: false,
        );
        attendanceProvider.updateLocationStatus(isAtOffice);

        final addressProvider = Provider.of<AddressProvider>(
          context,
          listen: false,
        );
        // 주소 업데이트 (효율적인 조건 체크 포함)
        await addressProvider.updateAddress(position);

        if (mapController != null) {
          await _updateMarkers();

          // 첫 번째 위치 로드 시 카메라 이동
          if (_isFirstLocationLoad) {
            await _moveCameraToCurrentLocation();
            _isFirstLocationLoad = false;
            print('첫 번째 로드 - 카메라를 현재 위치로 이동');
          } else {
            // 실시간으로 현재 위치 따라가기 (부드러운 이동)
            await _smoothMoveToCurrentLocation();
          }
        }

        print(
          '📍 현재 위치: ${FormatUtils.formatCoordinate(position.latitude)}, ${FormatUtils.formatCoordinate(position.longitude)}',
        );
        print('📏 사무실과의 거리: ${FormatUtils.formatDistance(distance)}');
        print('🏢 사무실 반경 내: $isAtOffice');
        print('🎯 ${FormatUtils.formatAccuracy(position.accuracy)}');
      }
    } catch (e) {
      print('위치 정보를 가져올 수 없습니다: $e');
    }
  }

  void _onMapReady(NaverMapController controller) async {
    print('🗺️ 네이버 지도 준비 완료');
    mapController = controller;
    _updateMarkers();
    // 맵 준비 후 현재 위치가 있으면 바로 이동
    if (_currentPosition != null) {
      _moveCameraToCurrentLocation();
    }
  }

  Future<void> _updateMarkers() async {
    if (mapController == null) return;

    try {
      print('🔄 마커 업데이트 시작 - 극한 메모리 최적화');

      // 기존 오버레이 모두 제거 (그래픽 메모리 정리)
      await mapController!.clearOverlays();

      // 최소한의 오버레이만 생성 (그래픽 메모리 절약)
      final overlays = <NAddableOverlay>{};

      // 회사 마커만 생성 (캡션 제거로 메모리 절약)
      final companyMarker = NMarker(
        id: 'company',
        position: const NLatLng(_companyLat, _companyLng),
      );
      // 캡션 제거 - 그래픽 메모리 절약
      overlays.add(companyMarker);

      // 현재 위치 마커는 조건부로만 (메모리 절약)
      if (_currentPosition != null) {
        final currentLocationMarker = NMarker(
          id: 'current_location',
          position: NLatLng(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
          ),
          // 귀여운 고양이 아이콘 적용 🐱
          icon: const NOverlayImage.fromAssetImage(
            'assets/icons/location_overlay_cat_icon.webp',
          ),
          size: const Size(65, 65), // 적당한 크기로 축소
        );
        overlays.add(currentLocationMarker);
      }

      // 50미터 반경 원 복원 (회사 위치 중심)
      final circle = NCircleOverlay(
        id: 'office_radius',
        center: const NLatLng(_companyLat, _companyLng),
        radius: 50.0,
        color: Colors.blue.withValues(alpha: 0.2),
        outlineColor: Colors.blue,
        outlineWidth: 2,
      );
      overlays.add(circle);

      // 한번에 모든 오버레이 추가
      if (overlays.isNotEmpty) {
        await mapController!.addOverlayAll(overlays);
      }

      print('✅ 마커 업데이트 완료 - ${overlays.length}개 오버레이 (메모리 최적화)');
    } catch (e) {
      print('❌ 마커 업데이트 실패: $e');
    }
  }

  Future<void> _moveCameraToCurrentLocation() async {
    if (mapController != null && _currentPosition != null) {
      try {
        final cameraUpdate = NCameraUpdate.scrollAndZoomTo(
          target: NLatLng(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
          ),
          zoom: 16.0, // home_screen_old.dart와 동일한 줌 레벨
        );

        // 단순한 애니메이션
        cameraUpdate.setAnimation(
          animation: NCameraAnimation.easing,
          duration: const Duration(milliseconds: 500),
        );

        await mapController!.updateCamera(cameraUpdate);
        print('✅ 카메라 이동 완료');
      } catch (e) {
        print('❌ 카메라 이동 실패: $e');
      }
    }
  }

  Future<void> _smoothMoveToCurrentLocation() async {
    if (mapController != null && _currentPosition != null) {
      try {
        // 부드러운 카메라 이동 (scrollAndZoomTo 사용)
        final cameraUpdate = NCameraUpdate.scrollAndZoomTo(
          target: NLatLng(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
          ),
          zoom: 17, // 과거 코드와 동일한 줌 레벨
        );

        await mapController!.updateCamera(cameraUpdate);
        print('✅ 부드러운 카메라 이동 완료');
      } catch (e) {
        print('❌ 부드러운 카메라 이동 실패: $e');
      }
    }
  }

  // 줌인 기능 추가

  Future<void> _zoomIn() async {
    if (mapController != null) {
      try {
        print('🔍 줌인 시작');
        final cameraUpdate = NCameraUpdate.zoomIn();
        cameraUpdate.setAnimation(
          animation: NCameraAnimation.easing,
          duration: const Duration(milliseconds: 300),
        );
        await mapController!.updateCamera(cameraUpdate);
        print('✅ 줌인 완료');
      } catch (e) {
        print('❌ 줌인 실패: $e');
      }
    }
  }

  // 줌아웃 기능 추가
  Future<void> _zoomOut() async {
    if (mapController != null) {
      try {
        print('🔍 줌아웃 시작');
        final cameraUpdate = NCameraUpdate.zoomOut();
        cameraUpdate.setAnimation(
          animation: NCameraAnimation.easing,
          duration: const Duration(milliseconds: 300),
        );
        await mapController!.updateCamera(cameraUpdate);
        print('✅ 줌아웃 완료');
      } catch (e) {
        print('❌ 줌아웃 실패: $e');
      }
    }
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    _locationService.stopLocationTracking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;

        DateTime now = DateTime.now();
        if (_lastBackPressTime == null ||
            now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
          _lastBackPressTime = now;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('한 번 더 누르면 앱이 종료됩니다.'),
              duration: Duration(seconds: 2),
            ),
          );
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              // 상단 파란색 헤더
              Container(
                width: double.infinity,
                height: 60,
                decoration: const BoxDecoration(color: Color(0xFF4285F4)),
                child: const Center(
                  child: Text(
                    '출근하자',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              // 회색 주소 바
              Container(
                width: double.infinity,
                height: 50,
                decoration: const BoxDecoration(
                  color: Color(0xFFF5F5F5),
                  border: Border(
                    bottom: BorderSide(color: Colors.grey, width: 0.5),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Consumer<AddressProvider>(
                    builder: (context, addressProvider, child) {
                      return Text(
                        addressProvider.currentAddress,
                        style: const TextStyle(
                          color: Colors.black87,
                          fontSize: 16,
                        ),
                      );
                    },
                  ),
                ),
              ),

              // 지도 영역
              Expanded(
                child: Stack(
                  children: [
                    NaverMap(
                      options: const NaverMapViewOptions(
                        // ======= 정상 작동 설정 복원 (home_screen_old.dart 기반) =======
                        initialCameraPosition: NCameraPosition(
                          target: NLatLng(_companyLat, _companyLng),
                          zoom: 16,
                        ),
                        // 지도 타입 및 라이트 모드 설정
                        mapType: NMapType.basic,
                        liteModeEnable: true,
                        // 지도 제스처 설정 (드래그 가능하게)
                        rotationGesturesEnable: false,
                        scrollGesturesEnable: true, // 드래그 활성화
                        tiltGesturesEnable: false,
                        zoomGesturesEnable: true, // 핀치 줌도 활성화
                        stopGesturesEnable: false,
                        // 지도 영역 제한 (한국 지역)
                        extent: NLatLngBounds(
                          southWest: NLatLng(31.43, 122.37),
                          northEast: NLatLng(44.35, 132.0),
                        ),
                      ),
                      onMapReady: _onMapReady,

                      onCameraChange: (position, reason) {
                        // 단순한 카메라 변경 콜백 (home_screen_old.dart 스타일)
                        setState(() {});
                      },
                      onCameraIdle: () {
                        // 카메라 이동 완료 시 메모리 정리 기회
                        print('📷 카메라 이동 완료');
                      },

                      onMapTapped: (point, latLng) {
                        // 지도 탭 이벤트 (필요 시 사용)
                        print(
                          '🗺️ 지도 탭: ${latLng.latitude}, ${latLng.longitude}',
                        );
                      },
                    ),

                    // 실시간 추적 버튼 (지도 좌하단으로 이동, 네이버 배너 위)
                    Positioned(
                      bottom: 40,
                      left: 16,
                      child: Consumer<RealtimeTrackingProvider>(
                        builder: (context, trackingProvider, child) {
                          return RealtimeTrackingButton(
                            onToggle: () async {
                              if (trackingProvider.isRealtimeEnabled) {
                                // 실시간 ON: 위치 추적 시작
                                _locationService.startLocationTracking();
                                await _getCurrentLocation();
                                _moveCameraToCurrentLocation();
                                print('✅ 실시간 추적 시작 - 카메라가 현재 위치를 따라다님');
                              } else {
                                // 실시간 OFF: 위치 추적 중지
                                _locationService.stopLocationTracking();
                                print('❌ 실시간 추적 중지');
                              }
                            },
                          );
                        },
                      ),
                    ),

                    // 현재 위치로 이동 버튼 (지도 우상단)
                    Positioned(
                      top: 16,
                      right: 16,
                      child: FloatingActionButton.small(
                        heroTag: "gps_button",
                        onPressed: _moveCameraToCurrentLocation,
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        child: const Icon(Icons.gps_fixed),
                      ),
                    ),

                    // 줌인/줌아웃 버튼 (지도 우측 중간)
                    Positioned(
                      bottom: 80, // 실시간 버튼과 충분히 분리
                      right: 16,
                      child: Column(
                        children: [
                          FloatingActionButton.small(
                            heroTag: "zoom_in_button",
                            onPressed: _zoomIn,
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black87,
                            child: const Icon(Icons.zoom_in),
                          ),
                          const SizedBox(height: 8),
                          FloatingActionButton.small(
                            heroTag: "zoom_out_button",
                            onPressed: _zoomOut,
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black87,
                            child: const Icon(Icons.zoom_out),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // 하단 정보 및 버튼 영역
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 알림 메시지
                    const Text(
                      '반경 50미터 안에 들어오면 출근 알림이 실행됩니다.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    const SizedBox(height: 8),

                    // 현재 거리 표시
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          color: Colors.blue,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _distanceToOffice != null
                              ? '현재거리: ${FormatUtils.formatDistance(_distanceToOffice!)}'
                              : '현재거리: 측정 중...',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.blue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // 출근/퇴근/설정 버튼
                    const AttendanceButtons(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
