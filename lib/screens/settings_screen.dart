import 'package:flutter/material.dart';
import '../widgets/setting_tile.dart';
import 'api_key_management_screen.dart';
import 'workplace_management_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('설정'),
        backgroundColor: const Color(0xFF4285F4),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // API 키 관리 섹션
          const Text(
            '보안 설정',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 12),
          SettingTile(
            icon: Icons.key,
            title: '설정 키 관리',
            subtitle: 'API 키를 안전하게 등록하고 관리합니다',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ApiKeyManagementScreen(),
                ),
              );
            },
          ),

          const SizedBox(height: 24),

          // 출근지 관리 섹션
          const Text(
            '출근지 설정',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 12),
          SettingTile(
            icon: Icons.location_on,
            title: '출근지 관리',
            subtitle: '출근지 위치를 등록하고 관리합니다 (최대 10개)',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const WorkplaceManagementScreen(),
                ),
              );
            },
          ),

          const SizedBox(height: 24),

          // 앱 정보 섹션
          const Text(
            '앱 정보',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 12),
          SettingTile(
            icon: Icons.info,
            title: '앱 정보',
            subtitle: '버전 정보 및 라이선스',
            onTap: () {
              _showAppInfo(context);
            },
          ),
        ],
      ),
    );
  }

  void _showAppInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('앱 정보'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('출근하자 v1.0.0'),
            SizedBox(height: 8),
            Text('출근 관리 앱'),
            SizedBox(height: 16),
            Text(
              '개발: Qabulls Team\n'
              '지도: 네이버 지도 API\n'
              '위치: Geolocator',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }
}
