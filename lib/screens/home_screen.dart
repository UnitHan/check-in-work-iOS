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
  Timer? _locationTimer;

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
    _startLocationTracking();
  }

  /// iOS 호환 서비스 초기화
  void _initializeServices() async {
    try {
      print('🚀 앱 초기화 시작 - iOS 호환 모드');

      // 1. 위치 서비스 활성화 확인
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print('❌ 위치 서비스가 비활성화됨');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('위치 서비스를 활성화해주세요.')),
          );
        }
        return;
      }

      // 2. 위치 권한 확인 및 요청
      LocationPermission permission = await Geolocator.checkPermission();
      print('📍 현재 위치 권한 상태: $permission');

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        print('📍 위치 권한 요청 결과: $permission');
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        print('❌ 위치 권한이 필요합니다');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('위치 권한이 필요합니다. 설정에서 허용해주세요.'),
              duration: Duration(seconds: 5),
            ),
          );
        }
      }

      // 3. 알림 권한 요청 (iOS 호환)
      await _requestNotificationPermission();

      print('✅ iOS 호환 권한 체크 완료');
      
      // LocationService 초기화 (권한 요청 포함)
      await _locationService.initialize();
      print('✅ LocationService 초기화 완료');

      // 위치 권한이 있으면 첫 위치 로드 (한 번만)
      await _loadInitialLocation();

      // 위치 변경 리스너 설정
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
          }
        }
      };

      print('✅ LocationService 초기화 완료');
    } catch (e) {
      print('❌ 초기화 중 오류 발생: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('초기화 중 오류가 발생했습니다: $e')),
        );
      }
    }
  }

  /// 초기 위치 로드 (권한 확인 후 한 번만 실행)
  Future<void> _loadInitialLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        print('📍 위치 권한 확인됨 - 첫 위치 로드 시작');
        _isFirstLocationLoad = true;
        await _getCurrentLocation();
      } else {
        print('⚠️ 위치 권한 없음 - 기본 위치 표시');
      }
    } catch (e) {
      print('❌ 초기 위치 로드 실패: $e');
    }
  }

  /// iOS 호환 알림 권한 요청
  Future<void> _requestNotificationPermission() async {
    try {
      final status = await Permission.notification.request();
      if (status == PermissionStatus.granted) {
        print('✅ 알림 권한 허용됨');
      } else if (status == PermissionStatus.permanentlyDenied) {
        print('⚠️ 알림 권한이 영구 거부됨 - 설정에서 수동 허용 필요');
        print('💡 앱은 알림 없이도 정상 작동합니다');
      } else {
        print('❌ 알림 권한 거부됨: $status');
      }
    } catch (e) {
      print('❌ 알림 권한 요청 오류: $e');
    }
  }

  /// 위치 추적 시작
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

  /// 현재 위치 가져오기
  Future<void> _getCurrentLocation() async {
    try {
      final realtimeProvider = Provider.of<RealtimeTrackingProvider>(
        context,
        listen: false,
      );

      // 첫 위치 로드는 항상 실행, Timer 호출 시에만 실시간 상태 체크
      bool isTimerCall = !_isFirstLocationLoad;
      if (isTimerCall && !realtimeProvider.isRealtimeEnabled) {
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
        await addressProvider.updateAddress(position);

        if (mapController != null) {
          await _updateMarkers();

          // 첫 번째 위치 로드 시 카메라 이동
          if (_isFirstLocationLoad) {
            await _moveCameraToCurrentLocation();
            _isFirstLocationLoad = false;
          } else {
            // 실시간으로 현재 위치 따라가기
            await _smoothMoveToCurrentLocation();
          }
        }

        print('📍 현재 위치: ${FormatUtils.formatCoordinate(position.latitude)}, ${FormatUtils.formatCoordinate(position.longitude)}');
        print('📏 사무실과의 거리: ${FormatUtils.formatDistance(distance)}');
        print('🏢 사무실 반경 내: $isAtOffice');
      }
    } catch (e) {
      print('위치 정보를 가져올 수 없습니다: $e');
    }
  }

  /// 지도 준비 완료 시 호출
  void _onMapReady(NaverMapController controller) async {
    print('🗺️ 네이버 지도 준비 완료');
    mapController = controller;
    await _updateMarkers();
    
    // 맵 준비 후 현재 위치가 있으면 바로 이동
    if (_currentPosition != null) {
      _moveCameraToCurrentLocation();
    }
  }

  /// 마커 업데이트
  Future<void> _updateMarkers() async {
    if (mapController == null) return;

    try {
      print('🔄 마커 업데이트 시작');

      // 기존 오버레이 제거
      await mapController!.clearOverlays();

      final overlays = <NAddableOverlay>{};

      // 회사 마커 생성
      final companyMarker = NMarker(
        id: 'company',
        position: const NLatLng(_companyLat, _companyLng),
        caption: NOverlayCaption(
          text: '회사',
          textSize: 14,
          color: Colors.white,
          haloColor: Colors.blue,
        ),
      );
      overlays.add(companyMarker);

      // 현재 위치 마커 생성
      if (_currentPosition != null) {
        final currentLocationMarker = NMarker(
          id: 'current_location',
          position: NLatLng(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
          ),
          icon: const NOverlayImage.fromAssetImage(
            'assets/icons/location_overlay_cat_icon.webp',
          ),
          size: const Size(65, 65),
        );
        overlays.add(currentLocationMarker);
      }

      // iOS 버전별 동적 반경 원 생성
      final double currentRadius = _locationService.currentOfficeRadius;
      final circle = NCircleOverlay(
        id: 'office_radius',
        center: const NLatLng(_companyLat, _companyLng),
        radius: currentRadius,
        color: Colors.blue.withValues(alpha: 0.2),
        outlineColor: Colors.blue,
        outlineWidth: 2,
      );
      overlays.add(circle);

      // 모든 오버레이 추가
      if (overlays.isNotEmpty) {
        await mapController!.addOverlayAll(overlays);
      }

      print('✅ 마커 업데이트 완료 - ${overlays.length}개 오버레이');
    } catch (e) {
      print('❌ 마커 업데이트 실패: $e');
    }
  }

  /// 현재 위치로 카메라 이동
  Future<void> _moveCameraToCurrentLocation() async {
    if (mapController != null && _currentPosition != null) {
      try {
        final cameraUpdate = NCameraUpdate.scrollAndZoomTo(
          target: NLatLng(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
          ),
          zoom: 16.0,
        );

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

  /// 부드러운 카메라 이동
  Future<void> _smoothMoveToCurrentLocation() async {
    if (mapController != null && _currentPosition != null) {
      try {
        final cameraUpdate = NCameraUpdate.scrollAndZoomTo(
          target: NLatLng(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
          ),
          zoom: 17,
        );

        await mapController!.updateCamera(cameraUpdate);
      } catch (e) {
        print('❌ 부드러운 카메라 이동 실패: $e');
      }
    }
  }

  /// 줌인
  Future<void> _zoomIn() async {
    if (mapController != null) {
      try {
        final cameraUpdate = NCameraUpdate.zoomIn();
        cameraUpdate.setAnimation(
          animation: NCameraAnimation.easing,
          duration: const Duration(milliseconds: 300),
        );
        await mapController!.updateCamera(cameraUpdate);
      } catch (e) {
        print('❌ 줌인 실패: $e');
      }
    }
  }

  /// 줌아웃
  Future<void> _zoomOut() async {
    if (mapController != null) {
      try {
        final cameraUpdate = NCameraUpdate.zoomOut();
        cameraUpdate.setAnimation(
          animation: NCameraAnimation.easing,
          duration: const Duration(milliseconds: 300),
        );
        await mapController!.updateCamera(cameraUpdate);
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
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent, // iOS 26 호환성을 위해 투명으로 설정
        statusBarIconBrightness: Brightness.light, // 흰색 아이콘
        statusBarBrightness: Brightness.dark, // iOS용
        systemNavigationBarColor: Colors.transparent, // iOS 26 추가 설정
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: PopScope(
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
          extendBodyBehindAppBar: false, // iOS 26 호환성
          body: SafeArea(
            top: false, // 상태바 영역 제외
            child: Column(
              children: [
                // 상단 파란색 헤더 (상태바 포함)
                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(color: Color(0xFF4285F4)),
                  child: SafeArea(
                    bottom: false,
                    child: Container(
                      height: 60,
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
                          initialCameraPosition: NCameraPosition(
                            target: NLatLng(_companyLat, _companyLng),
                            zoom: 16,
                          ),
                          mapType: NMapType.basic,
                          liteModeEnable: false,
                          indoorEnable: false,
                          rotationGesturesEnable: false,
                          scrollGesturesEnable: true,
                          tiltGesturesEnable: false,
                          zoomGesturesEnable: true,
                          stopGesturesEnable: false,
                          extent: NLatLngBounds(
                            southWest: NLatLng(31.43, 122.37),
                            northEast: NLatLng(44.35, 132.0),
                          ),
                          locationButtonEnable: false,
                          consumeSymbolTapEvents: false,
                        ),
                        onMapReady: _onMapReady,
                        onCameraChange: (reason, animated) {
                          setState(() {});
                        },
                        onCameraIdle: () {
                          print('📷 카메라 이동 완료');
                        },
                        onMapTapped: (point, latLng) {
                          print('🗺️ 지도 탭: ${latLng.latitude}, ${latLng.longitude}');
                        },
                      ),

                      // 실시간 추적 버튼 (지도 좌하단)
                      Positioned(
                        bottom: 40,
                        left: 16,
                        child: Consumer<RealtimeTrackingProvider>(
                          builder: (context, trackingProvider, child) {
                            return RealtimeTrackingButton(
                              onToggle: () async {
                                if (trackingProvider.isRealtimeEnabled) {
                                  _locationService.startLocationTracking();
                                  await _getCurrentLocation();
                                  _moveCameraToCurrentLocation();
                                } else {
                                  _locationService.stopLocationTracking();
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
                        bottom: 80,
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
                      // 동적 알림 메시지
                      Text(
                        '반경 ${_locationService.currentOfficeRadius.round()}미터 안에 들어오면 출근 알림이 실행됩니다.',
                        style: const TextStyle(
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
      ),
    );
  }
}