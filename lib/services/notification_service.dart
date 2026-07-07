import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    print('🚀 알림 서비스 초기화 시작...');
    
    try {
      // iOS 16.7 호환: 타임존 초기화를 더 안전하게
      try {
        tz.initializeTimeZones();
        print('⏰ 타임존 초기화 완료');
      } catch (e) {
        print('⚠️ 타임존 초기화 실패 (무시): $e');
      }

      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      
      // iOS 16.7 호환: 더 보수적인 권한 요청
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: false,  // 수동으로 요청하도록 변경
        requestBadgePermission: false,
        requestSoundPermission: false,
        requestProvisionalPermission: false,
        requestCriticalPermission: false,
        onDidReceiveLocalNotification: null,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );
      
      print('📱 알림 플러그인 초기화 완료');
      
      // iOS 16.7 호환: 권한 요청을 별도로 안전하게 처리
      try {
        await _requestPermissions();
      } catch (e) {
        print('⚠️ 알림 권한 요청 실패 (앱은 계속 동작): $e');
      }
      
      print('✅ 알림 서비스 초기화 완료');
      
    } catch (e) {
      print('❌ 알림 서비스 초기화 실패: $e');
      // iOS 16.7에서는 rethrow하지 않고 무시
      print('⚠️ 알림 없이 앱을 계속 진행합니다');
    }
  }

  Future<void> _requestPermissions() async {
    print('🔔 알림 권한 요청 시작...');
    
    final androidImplementation = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidImplementation != null) {
      print('📱 Android 플랫폼 감지');
      final granted = await androidImplementation.requestNotificationsPermission();
      print('Android 알림 권한 결과: $granted');
    }

    final iosImplementation = _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();

    if (iosImplementation != null) {
      print('📱 iOS 플랫폼 감지');
      try {
        final granted = await iosImplementation.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
          critical: false,
          provisional: false,
        );
        print('✅ iOS 알림 권한 요청 결과: $granted');
        
        // iOS에서 권한 상태를 추가로 확인
        await _checkiOSPermissionStatus();
        
        // 테스트 알림 발송
        await _sendTestNotification();
        
      } catch (e) {
        print('❌ iOS 알림 권한 요청 실패: $e');
      }
    }
    
    print('🔔 알림 권한 요청 완료');
  }
  
  // 테스트 알림 발송
  Future<void> _sendTestNotification() async {
    try {
      print('🧪 테스트 알림 발송 시도...');
      await Future.delayed(const Duration(seconds: 2)); // 2초 후 발송
      
      await showNotification(
        id: 999,
        title: '🔔 알림 서비스 테스트',
        body: '알림이 정상적으로 작동합니다!',
        payload: 'test',
      );
      
    } catch (e) {
      print('❌ 테스트 알림 발송 실패: $e');
    }
  }

  // iOS 전용 권한 상태 확인 메서드 추가
  Future<void> _checkiOSPermissionStatus() async {
    try {
      final iosImplementation = _notifications
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      
      if (iosImplementation != null) {
        print('📋 iOS 알림 권한 상세 상태 확인 중...');
        
        // iOS에서 활성화된 알림 설정 확인
        try {
          // 현재 보류 중인 알림 확인
          final pendingRequests = await _notifications.pendingNotificationRequests();
          print('📬 현재 보류 중인 알림: ${pendingRequests.length}개');
          
          // 활성 알림 확인
          final activeNotifications = await _notifications.getActiveNotifications();
          print('🔔 현재 활성 알림: ${activeNotifications.length}개');
          
        } catch (e) {
          print('⚠️ iOS 알림 상태 상세 확인 실패: $e');
        }
        
        print('✅ iOS 알림 시스템 준비 완료');
      }
    } catch (e) {
      print('❌ iOS 권한 상태 확인 오류: $e');
    }
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      print('🔔 알림 표시 시도: ID=$id, 제목="$title", 내용="$body"');
      
      const androidDetails = AndroidNotificationDetails(
        'attendance_channel',
        '출퇴근 알림',
        channelDescription: '출퇴근 인증 관련 알림',
        importance: Importance.high,
        priority: Priority.high,
        showWhen: true,
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        categoryIdentifier: 'attendance_category',
        threadIdentifier: 'attendance_thread',
      );

      const details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _notifications.show(id, title, body, details, payload: payload);
      print('✅ 알림 표시 완료: ID=$id');
      
      // iOS 시뮬레이터에서 알림 상태 추가 확인
      final pendingNotifications = await _notifications.pendingNotificationRequests();
      print('📋 대기 중인 알림 수: ${pendingNotifications.length}');
      
    } catch (e) {
      print('❌ 알림 표시 실패: $e');
      print('🔍 알림 서비스 상태를 확인해주세요.');
    }
  }

  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'attendance_channel',
      '출퇴근 알림',
      channelDescription: '출퇴근 인증 관련 알림',
      importance: Importance.high,
      priority: Priority.high,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(scheduledTime, tz.local),
      details,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: payload,
    );
  }

  Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id);
  }

  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  void _onNotificationTapped(NotificationResponse response) {
    // 알림 탭 처리
    print('알림 탭됨: ${response.payload}');
  }
}
