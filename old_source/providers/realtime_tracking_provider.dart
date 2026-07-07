import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

class RealtimeTrackingProvider extends ChangeNotifier {
  bool _isRealtimeEnabled = true; // 기본값: ON (첫 실행 시만)
  bool _isButtonCooldown = false; // 버튼 쿨다운 상태
  Timer? _cooldownTimer;

  bool get isRealtimeEnabled => _isRealtimeEnabled;
  bool get isButtonCooldown => _isButtonCooldown;

  // 초기화 시 저장된 상태 복원
  RealtimeTrackingProvider() {
    _loadState();
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    _isRealtimeEnabled =
        prefs.getBool('isRealtimeEnabled') ?? true; // 첫 실행 시만 ON
    notifyListeners();
    print('🔄 실시간 추적 상태 복원: $_isRealtimeEnabled');
  }

  Future<void> _saveState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isRealtimeEnabled', _isRealtimeEnabled);
    print('💾 실시간 추적 상태 저장: $_isRealtimeEnabled');
  }

  // 실시간 추적 ON/OFF 토글
  void toggleRealtimeTracking() {
    if (_isButtonCooldown) return; // 쿨다운 중이면 무시

    _isRealtimeEnabled = !_isRealtimeEnabled;
    _saveState(); // 상태 변경 시 저장
    _startCooldown();
    notifyListeners();
  }

  // 5초 쿨다운 시작
  void _startCooldown() {
    _isButtonCooldown = true;
    notifyListeners();

    _cooldownTimer = Timer(const Duration(seconds: 5), () {
      _isButtonCooldown = false;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }
}
