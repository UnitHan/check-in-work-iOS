import 'package:flutter/foundation.dart';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_service.dart';

class AttendanceProvider extends ChangeNotifier {
  bool _isCheckedIn = false;
  bool _canCheckIn = false;
  bool _canCheckOut = false;
  bool _isAtOffice = false;
  DateTime? _lastCheckInTime;
  DateTime? _lastCheckOutTime;

  // 알림 중복 방지를 위한 상태 추적
  bool _noonNotificationShown = false;
  bool _eveningNotificationShown = false;
  
  // 시간 기반 알림 타이머
  Timer? _timeBasedNotificationTimer;

  bool get isCheckedIn => _isCheckedIn;
  bool get canCheckIn => _canCheckIn && _isAtOffice && !_isCheckedIn;
  bool get canCheckOut => _canCheckOut && _isCheckedIn;
  bool get isAtOffice => _isAtOffice;
  DateTime? get lastCheckInTime => _lastCheckInTime;
  DateTime? get lastCheckOutTime => _lastCheckOutTime;

  final NotificationService _notificationService = NotificationService();

  AttendanceProvider() {
    _loadData();
    _initializeNotifications();
    _scheduleTimeChecks();
    _initializePermissions();
    _startTimeBasedNotifications();
  }

  void _scheduleTimeChecks() {
    // 기존 타이머가 있다면 취소
    _timeBasedNotificationTimer?.cancel();
    
    // 매분마다 퇴근 시간 체크
    _timeBasedNotificationTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      if (_isCheckedIn) {
        _updateCheckOutStatus();
      }
    });
  }

  /// 플랫폼별 권한 초기화
  Future<void> _initializePermissions() async {
    try {
      print('🚀 앱 초기화 시작 - 필수 권한 요청');
      // 권한 요청은 HomeScreen에서 직접 처리
      print('✅ 권한 요청 준비 완료');
    } catch (e) {
      print('❌ 권한 초기화 오류: $e');
    }
  }

  Future<void> _initializeNotifications() async {
    await _notificationService.initialize();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    _isCheckedIn = prefs.getBool('isCheckedIn') ?? false;

    final lastCheckInMillis = prefs.getInt('lastCheckInTime');
    if (lastCheckInMillis != null) {
      _lastCheckInTime = DateTime.fromMillisecondsSinceEpoch(lastCheckInMillis);
    }

    final lastCheckOutMillis = prefs.getInt('lastCheckOutTime');
    if (lastCheckOutMillis != null) {
      _lastCheckOutTime = DateTime.fromMillisecondsSinceEpoch(
        lastCheckOutMillis,
      );
    }

    notifyListeners();
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isCheckedIn', _isCheckedIn);

    if (_lastCheckInTime != null) {
      await prefs.setInt(
        'lastCheckInTime',
        _lastCheckInTime!.millisecondsSinceEpoch,
      );
    }

    if (_lastCheckOutTime != null) {
      await prefs.setInt(
        'lastCheckOutTime',
        _lastCheckOutTime!.millisecondsSinceEpoch,
      );
    }
  }

  void updateLocationStatus(bool isAtOffice) {
    _isAtOffice = isAtOffice;
    print(
      '🔍 AttendanceProvider: 위치 상태 업데이트 - isAtOffice: $isAtOffice, isCheckedIn: $_isCheckedIn',
    );

    // 당일 이미 출근/퇴근을 모두 완료한 경우 체크
    bool hasCompletedWorkToday = _hasCompletedWorkToday();

    if (isAtOffice && !_isCheckedIn && !hasCompletedWorkToday) {
      _canCheckIn = true;
      print('✅ 출근 버튼 활성화!');
      _showCheckInNotification();
    } else {
      _canCheckIn = false;
      if (hasCompletedWorkToday) {
        print('❌ 출근 버튼 비활성화 (당일 출근/퇴근 완료)');
      } else {
        print('❌ 출근 버튼 비활성화 (사무실 밖이거나 이미 출근함)');
      }
    }

    // 출근한 상태에서 퇴근 시간 체크
    if (_isCheckedIn) {
      _updateCheckOutStatus();
    }

    notifyListeners();
  }

  void _updateCheckOutStatus() {
    final now = DateTime.now();
    final currentHour = now.hour;

    // 출근 인증을 하지 않았으면 퇴근 버튼 활성화 안함
    if (!_isCheckedIn) {
      print('❌ 출근 인증을 하지 않아서 퇴근 버튼 비활성화');
      return;
    }

    // 오후 12시(정오) 이후부터 퇴근 가능 (오후 휴가, 이른 퇴근 고려)
    bool canCheckOutByTime = currentHour >= 12;
    bool canCheckOutByWorkHours = false;

    if (_lastCheckInTime != null) {
      final workDuration = now.difference(_lastCheckInTime!);
      // 최소 4시간 근무 후 퇴근 가능
      canCheckOutByWorkHours = workDuration.inHours >= 4;
      print(
        '🕐 퇴근 시간 체크: 현재시간 ${currentHour}시, 근무시간 ${workDuration.inHours}시간',
      );
    }

    print(
      '🔍 퇴근 조건 체크: 시간조건($canCheckOutByTime), 근무시간조건($canCheckOutByWorkHours), 현재퇴근가능($_canCheckOut)',
    );

    if ((canCheckOutByTime || canCheckOutByWorkHours) && !_canCheckOut) {
      _canCheckOut = true;
      print('✅ 퇴근 버튼 활성화!');

      // 오후 12시 알림 (한 번만)
      if (currentHour == 12 && !_noonNotificationShown) {
        _showCheckOutNotification("오후 12시가 되어 퇴근 처리가 가능합니다!");
        _noonNotificationShown = true;
        print('🔔 오후 12시 퇴근 알림 발송');
      }

      // 오후 5시 알림 (한 번만)
      if (currentHour == 17 && !_eveningNotificationShown) {
        _showCheckOutNotification("퇴근 시간입니다. 퇴근 인증을 해주세요!");
        _eveningNotificationShown = true;
        print('🔔 오후 5시 퇴근 알림 발송');
      }

      notifyListeners();
    } else if (_canCheckOut && !(canCheckOutByTime || canCheckOutByWorkHours)) {
      _canCheckOut = false;
      print('❌ 퇴근 버튼 비활성화');
      notifyListeners();
    }
  }

  Future<void> _showCheckInNotification() async {
    await _notificationService.showNotification(
      id: 1,
      title: '출근 인증',
      body: '사무실에 도착했습니다. 출근 인증을 해주세요!',
    );
  }

  Future<void> _showCheckOutNotification([String? customMessage]) async {
    await _notificationService.showNotification(
      id: 2,
      title: '퇴근 인증',
      body: customMessage ?? '퇴근 처리가 가능합니다. 퇴근 인증을 해주세요!',
    );
  }

  void enableCheckOut() {
    _canCheckOut = true;
    _showCheckOutNotification();
    notifyListeners();
  }

  Future<void> showAfternoonVacationDialog() async {
    // 오후 휴가 다이얼로그 표시 기능 (추후 구현)
  }

  // 당일 출근/퇴근을 모두 완료했는지 확인
  bool _hasCompletedWorkToday() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // 당일 출근 시간이 있는지 확인
    bool hasCheckedInToday = false;
    if (_lastCheckInTime != null) {
      final checkInDate = DateTime(
        _lastCheckInTime!.year,
        _lastCheckInTime!.month,
        _lastCheckInTime!.day,
      );
      hasCheckedInToday = checkInDate.isAtSameMomentAs(today);
    }

    // 당일 퇴근 시간이 있는지 확인
    bool hasCheckedOutToday = false;
    if (_lastCheckOutTime != null) {
      final checkOutDate = DateTime(
        _lastCheckOutTime!.year,
        _lastCheckOutTime!.month,
        _lastCheckOutTime!.day,
      );
      hasCheckedOutToday = checkOutDate.isAtSameMomentAs(today);
    }

    bool completed = hasCheckedInToday && hasCheckedOutToday;
    print(
      '📅 당일 근무 완료 체크: 출근($hasCheckedInToday) + 퇴근($hasCheckedOutToday) = $completed',
    );

    return completed;
  }

  /// 시간 기반 알림 시스템 시작
  void _startTimeBasedNotifications() {
    // 매분마다 시간 체크
    _timeBasedNotificationTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      _checkTimeBasedNotifications();
    });
    
    // 즉시 한 번 체크
    _checkTimeBasedNotifications();
    print('⏰ 시간 기반 알림 시스템 시작됨');
  }

  /// 시간 기반 알림 체크
  void _checkTimeBasedNotifications() {
    final now = DateTime.now();
    final currentHour = now.hour;
    final currentMinute = now.minute;
    
    // 12시 정각 퇴근 알림 (12:00)
    if (currentHour == 12 && currentMinute == 0 && !_noonNotificationShown) {
      _showNoonCheckOutNotification();
      _noonNotificationShown = true;
      print('🕐 12시 퇴근 알림 발송됨');
    }
    
    // 오후 5시 퇴근 알림 (17:00)  
    if (currentHour == 17 && currentMinute == 0 && !_eveningNotificationShown) {
      _showEveningCheckOutNotification();
      _eveningNotificationShown = true;
      print('� 5시 퇴근 알림 발송됨');
    }
    
    // 자정에 알림 상태 초기화 (00:00)
    if (currentHour == 0 && currentMinute == 0) {
      _noonNotificationShown = false;
      _eveningNotificationShown = false;
      print('🔄 일일 알림 상태 초기화됨');
    }
  }

  /// 12시 퇴근 알림
  Future<void> _showNoonCheckOutNotification() async {
    // 출근한 상태이고 아직 퇴근하지 않은 경우만 알림
    if (_isCheckedIn) {
      await _notificationService.showNotification(
        id: 3,
        title: '🍽️ 점심시간 퇴근 알림',
        body: '12시가 되었습니다. 점심 드시고 퇴근 처리 가능합니다!',
      );
    }
  }

  /// 오후 5시 퇴근 알림
  Future<void> _showEveningCheckOutNotification() async {
    // 출근한 상태이고 아직 퇴근하지 않은 경우만 알림
    if (_isCheckedIn) {
      await _notificationService.showNotification(
        id: 4,
        title: '🌅 정규 퇴근 알림',
        body: '퇴근 시간입니다. 퇴근 인증을 해주세요!',
      );
    }
  }

  /// 출근 처리
  Future<void> checkIn() async {
    if (!_canCheckIn || !_isAtOffice || _isCheckedIn) {
      print('❌ 출근 불가: canCheckIn=$_canCheckIn, isAtOffice=$_isAtOffice, isCheckedIn=$_isCheckedIn');
      return;
    }

    _isCheckedIn = true;
    _lastCheckInTime = DateTime.now();
    _canCheckIn = false;

    // 출근 시 알림 상태 초기화
    _noonNotificationShown = false;
    _eveningNotificationShown = false;

    // 출근 처리 후 퇴근 상태 즉시 체크
    _updateCheckOutStatus();
    
    await _saveData();
    
    await _notificationService.showNotification(
      id: 10,
      title: '✅ 출근 완료',
      body: '출근이 정상적으로 처리되었습니다.',
    );
    
    print('✅ 출근 처리 완료: ${_lastCheckInTime}');
    notifyListeners();
  }

  /// 퇴근 처리
  Future<void> checkOut() async {
    if (!_canCheckOut || !_isCheckedIn) {
      print('❌ 퇴근 불가: canCheckOut=$_canCheckOut, isCheckedIn=$_isCheckedIn');
      return;
    }

    _isCheckedIn = false;
    _lastCheckOutTime = DateTime.now();
    _canCheckOut = false;

    // 퇴근 시 알림 상태 리셋
    _noonNotificationShown = false;
    _eveningNotificationShown = false;
    
    await _saveData();
    
    await _notificationService.showNotification(
      id: 11,
      title: '✅ 퇴근 완료',
      body: '퇴근이 정상적으로 처리되었습니다. 수고하셨습니다!',
    );
    
    print('✅ 퇴근 처리 완료: ${_lastCheckOutTime}');
    notifyListeners();
  }

  @override
  void dispose() {
    _timeBasedNotificationTimer?.cancel();
    super.dispose();
  }
}
