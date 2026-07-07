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
    _safeInitialize();
  }

  /// iOS 16.7 호환성을 위한 안전한 순차적 초기화
  Future<void> _safeInitialize() async {
    try {
      // 1단계: 기본 데이터 로딩 (필수)
      await _loadData();
      
      // 2단계: 알림 서비스 초기화 (선택적)
      await _initializeNotifications().catchError((e) {
        print('⚠️ 알림 서비스 초기화 실패 (무시): $e');
      });
      
      // 3단계: 권한 체크 (선택적)
      await _initializePermissions().catchError((e) {
        print('⚠️ 권한 초기화 실패 (무시): $e');
      });
      
      // 4단계: 타이머 설정 (마지막)
      _scheduleTimeChecks();
      _startTimeBasedNotifications();
      
      print('✅ AttendanceProvider 초기화 완료');
    } catch (e) {
      print('❌ AttendanceProvider 초기화 오류: $e');
      // 오류가 발생해도 앱이 계속 동작하도록 함
    }
  }

  /// 시간 기반 체크 스케줄 설정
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
    try {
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
      print('✅ 출석 데이터 로딩 완료');
    } catch (e) {
      print('❌ 출석 데이터 로딩 실패: $e');
      // 기본값으로 초기화
      _isCheckedIn = false;
      _lastCheckInTime = null;
      _lastCheckOutTime = null;
      notifyListeners();
    }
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
      title: '🌅 퇴근 완료',
      body: '퇴근이 정상적으로 처리되었습니다. 수고하셨습니다!',
    );
    
    print('✅ 퇴근 처리 완료: ${_lastCheckOutTime}');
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
      }

      // 오후 5시 알림 (한 번만)
      if (currentHour == 17 && !_eveningNotificationShown) {
        _showCheckOutNotification("정규 퇴근 시간입니다. 퇴근 인증을 해주세요!");
        _eveningNotificationShown = true;
      }

      notifyListeners();
    }
  }

  /// 당일 출근/퇴근 완료 여부 확인
  bool _hasCompletedWorkToday() {
    if (_lastCheckInTime == null || _lastCheckOutTime == null) {
      return false;
    }

    final today = DateTime.now();
    final checkInDate = _lastCheckInTime!;
    final checkOutDate = _lastCheckOutTime!;

    // 오늘 출근하고 오늘 퇴근했는지 확인
    bool checkedInToday = checkInDate.year == today.year &&
        checkInDate.month == today.month &&
        checkInDate.day == today.day;

    bool checkedOutToday = checkOutDate.year == today.year &&
        checkOutDate.month == today.month &&
        checkOutDate.day == today.day;

    return checkedInToday && checkedOutToday && checkOutDate.isAfter(checkInDate);
  }

  Future<void> _showCheckInNotification() async {
    await _notificationService.showNotification(
      id: 1,
      title: '🏢 사무실 도착!',
      body: '사무실에 도착하셨군요. 출근 인증을 해주세요!',
    );
  }

  Future<void> _showCheckOutNotification(String message) async {
    await _notificationService.showNotification(
      id: 2,
      title: '🌅 퇴근 알림',
      body: message,
    );
  }

  /// 시간 기반 알림 시작 (12시, 17시)
  void _startTimeBasedNotifications() {
    Timer.periodic(const Duration(minutes: 5), (timer) {
      _checkTimeBasedNotifications();
    });
  }

  /// 시간 기반 알림 체크 (12시, 17시)
  void _checkTimeBasedNotifications() {
    if (!_isCheckedIn) return;

    final now = DateTime.now();
    final hour = now.hour;
    final minute = now.minute;

    // 정확히 12:00에 12시 퇴근 알림
    if (hour == 12 && minute == 0 && !_noonNotificationShown) {
      _notificationService.showNotification(
        id: 20,
        title: '🕛 12시 퇴근 알림',
        body: '오후 12시입니다. 필요시 퇴근 인증을 해주세요!',
      );
      _noonNotificationShown = true;
      print('📢 12시 알림 발송됨');
    }

    // 정확히 17:00에 정규 퇴근 알림
    if (hour == 17 && minute == 0 && !_eveningNotificationShown) {
      _notificationService.showNotification(
        id: 21,
        title: '🌅 정규 퇴근 알림',
        body: '퇴근 시간입니다. 퇴근 인증을 해주세요!',
      );
      _eveningNotificationShown = true;
      print('📢 17시 알림 발송됨');
    }
  }

  /// 수동 퇴근 확인 (테스트용)
  void manualCheckOutConfirmation() {
    if (_isCheckedIn) {
      _updateCheckOutStatus();
    }
  }

  /// Provider 정리 시 타이머 해제
  @override
  void dispose() {
    _timeBasedNotificationTimer?.cancel();
    super.dispose();
  }

  /// 디버깅을 위한 상태 출력
  void printCurrentStatus() {
    print('=== AttendanceProvider 현재 상태 ===');
    print('출근 상태: $_isCheckedIn');
    print('출근 가능: $_canCheckIn');
    print('퇴근 가능: $_canCheckOut');
    print('사무실 위치: $_isAtOffice');
    print('마지막 출근 시간: $_lastCheckInTime');
    print('마지막 퇴근 시간: $_lastCheckOutTime');
    print('12시 알림 표시됨: $_noonNotificationShown');
    print('17시 알림 표시됨: $_eveningNotificationShown');
    print('=====================================');
  }

  /// 상태 초기화 (디버그 목적)
  Future<void> resetAllData() async {
    _isCheckedIn = false;
    _canCheckIn = false;
    _canCheckOut = false;
    _lastCheckInTime = null;
    _lastCheckOutTime = null;
    _noonNotificationShown = false;
    _eveningNotificationShown = false;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('isCheckedIn');
    await prefs.remove('lastCheckInTime');
    await prefs.remove('lastCheckOutTime');
    
    notifyListeners();
    print('✅ AttendanceProvider 상태 초기화 완료');
  }
}