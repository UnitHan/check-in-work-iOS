import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/attendance_provider.dart';
import '../screens/webview_screen.dart';

class AttendanceButtons extends StatelessWidget {
  const AttendanceButtons({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AttendanceProvider>(
      builder: (context, provider, child) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // 출근 버튼
            _buildAttendanceButton(
              context: context,
              title: '출근',
              icon: Icons.login,
              color: Colors.green,
              isEnabled: provider.canCheckIn,
              onPressed: () => _handleCheckIn(context, provider),
            ),

            // 퇴근 버튼
            _buildAttendanceButton(
              context: context,
              title: '퇴근',
              icon: Icons.logout,
              color: Colors.orange,
              isEnabled: provider.canCheckOut,
              onPressed: () => _handleCheckOut(context, provider),
            ),

            // 설정 버튼
            _buildAttendanceButton(
              context: context,
              title: '설정',
              icon: Icons.settings,
              color: Colors.blue,
              isEnabled: true,
              onPressed: () => _handleSettings(context),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAttendanceButton({
    required BuildContext context,
    required String title,
    required IconData icon,
    required Color color,
    required bool isEnabled,
    required VoidCallback onPressed,
  }) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0),
        child: ElevatedButton(
          onPressed: isEnabled ? onPressed : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: isEnabled ? color : Colors.grey.shade300,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: isEnabled ? 4 : 1,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 32,
                color: isEnabled ? Colors.white : Colors.grey.shade600,
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isEnabled ? Colors.white : Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleCheckIn(BuildContext context, AttendanceProvider provider) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const WebViewScreen(
          title: '출근 인증',
          url: 'https://www.docswave.com', // 실제 docswave URL로 교체
          isCheckIn: true,
        ),
      ),
    );
  }

  void _handleCheckOut(BuildContext context, AttendanceProvider provider) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const WebViewScreen(
          title: '퇴근 인증',
          url: 'https://www.docswave.com', // 실제 docswave URL로 교체
          isCheckIn: false,
        ),
      ),
    );
  }

  void _handleSettings(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('설정'),
            backgroundColor: const Color(0xFF4285F4),
            foregroundColor: Colors.white,
          ),
          body: const Center(
            child: Text(
              '설정 화면',
              style: TextStyle(fontSize: 24),
            ),
          ),
        ),
      ),
    );
  }
}
