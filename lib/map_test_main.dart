import 'package:flutter/material.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 네이버 지도 초기화
  try {
    await FlutterNaverMap().init(
      clientId: '1ovwfwv1ir',
      onAuthFailed: (ex) {
        print('❌ 네이버 지도 인증 실패: $ex');
      },
    );
    print('✅ 네이버 지도 초기화 완료');
  } catch (e) {
    print('❌ 네이버 지도 초기화 실패: $e');
  }
  
  runApp(const MapTestApp());
}

class MapTestApp extends StatelessWidget {
  const MapTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '지도 테스트',
      home: const MapTestScreen(),
    );
  }
}

class MapTestScreen extends StatefulWidget {
  const MapTestScreen({super.key});

  @override
  State<MapTestScreen> createState() => _MapTestScreenState();
}

class _MapTestScreenState extends State<MapTestScreen> {
  static const double _companyLat = 37.561912034452845;
  static const double _companyLng = 126.8344745663847;
  
  bool _mapReady = false;
  String _statusMessage = '지도 초기화 중...';
  
  void _onMapReady(NaverMapController controller) {
    print('🗺️ [TEST] 네이버 지도 준비 완료!');
    setState(() {
      _mapReady = true;
      _statusMessage = '지도 로딩 성공! 탭해보세요.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('네이버 지도 테스트'),
        backgroundColor: Colors.blue,
      ),
      body: Column(
        children: [
          // 상태 표시
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: _mapReady ? Colors.green.withOpacity(0.2) : Colors.orange.withOpacity(0.2),
            child: Text(
              _statusMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: _mapReady ? Colors.green.shade700 : Colors.orange.shade700,
              ),
            ),
          ),
          // 지도 영역
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.blue, width: 2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: NaverMap(
                  options: const NaverMapViewOptions(
                    initialCameraPosition: NCameraPosition(
                      target: NLatLng(_companyLat, _companyLng),
                      zoom: 16,
                    ),
                    mapType: NMapType.basic,
                    liteModeEnable: false,
                    indoorEnable: false,
                    rotationGesturesEnable: true,
                    scrollGesturesEnable: true,
                    tiltGesturesEnable: true,
                    zoomGesturesEnable: true,
                    locationButtonEnable: false,
                    consumeSymbolTapEvents: false,
                  ),
                  onMapReady: _onMapReady,
                  onMapTapped: (point, latLng) {
                    print('🗺️ [TEST] 지도 탭됨: ${latLng.latitude}, ${latLng.longitude}');
                    setState(() {
                      _statusMessage = '지도 탭됨! 좌표: ${latLng.latitude.toStringAsFixed(4)}, ${latLng.longitude.toStringAsFixed(4)}';
                    });
                  },
                  onCameraChange: (reason, animated) {
                    print('📷 [TEST] 카메라 변경: $reason');
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}