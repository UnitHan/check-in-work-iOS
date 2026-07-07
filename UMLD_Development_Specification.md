# 📱 Universal Memory Leak Detector (UMLD) 
## 범용 메모리 누수 검출 앱 개발 문서

---

## 🎯 **프로젝트 개요**

### **프로젝트명**: Universal Memory Leak Detector (UMLD)
### **목적**: Android 단말에 설치된 모든 앱의 메모리 누수 여부를 측정하는 3rd party 앱
### **대상**: 네이티브, 하이브리드, Flutter, React Native 등 모든 앱 유형
### **플랫폼**: Android (API 21+)

---

## 🏗️ **아키텍처 설계**

### **1. 기술 스택**
```
Frontend: Flutter (현재 UI 활용)
Backend: Kotlin/Java (Android Native)
데이터베이스: SQLite (로컬 저장)
권한: SYSTEM_ALERT_WINDOW, GET_TASKS, DUMP, PACKAGE_USAGE_STATS
```

### **2. 시스템 구조**
```
┌─────────────────────────────────────────┐
│              Flutter UI Layer           │
├─────────────────────────────────────────┤
│          Memory Analysis Engine         │
├─────────────────────────────────────────┤
│         Android Native Bridge          │
├─────────────────────────────────────────┤
│       System Memory Monitoring         │
└─────────────────────────────────────────┘
```

---

## 📋 **기능 명세서**

### **핵심 기능**

#### **1. 앱 스캐너 (App Scanner)**
- 설치된 모든 앱 목록 조회
- 앱 유형 자동 감지 (Native, Hybrid, Flutter, React Native)
- 앱별 기본 정보 표시 (패키지명, 버전, 크기)

#### **2. 메모리 모니터링 (Memory Monitoring)**
```dart
// 현재 구현된 MemoryLeakDetector 확장
class UniversalMemoryDetector {
  // 타겟 앱 PID로 메모리 추적
  void monitorApp(String packageName, int pid);
  
  // 다중 앱 동시 모니터링
  void monitorMultipleApps(List<String> packageNames);
  
  // 앱별 메모리 프로파일 생성
  MemoryProfile generateProfile(String packageName);
}
```

#### **3. 메모리 누수 분석 (Leak Analysis)**
- **PSS (Proportional Set Size)** 추적
- **Heap 메모리 분석**
- **Native 메모리 모니터링**
- **GPU 메모리 사용량**
- **연속 증가 패턴 감지**

#### **4. 실시간 차트 (Real-time Charts)**
```dart
// 현재 MemoryLeakTestWidget 기반 확장
class UniversalMemoryChartWidget extends StatefulWidget {
  final String targetPackage;
  final Duration monitoringDuration;
  
  // 다중 앱 비교 차트
  Widget buildComparisonChart(List<String> packages);
  
  // 메모리 유형별 분리 차트
  Widget buildDetailedChart(MemoryType type);
}
```

#### **5. 보고서 생성 (Report Generation)**
- PDF 보고서 생성
- 이메일 전송 기능
- CSV 데이터 내보내기
- 스크린샷 첨부

---

## 🔧 **기술적 구현 방안**

### **1. 권한 시스템**

#### **필수 권한**
```xml
<!-- Android Manifest -->
<uses-permission android:name="android.permission.SYSTEM_ALERT_WINDOW" />
<uses-permission android:name="android.permission.GET_TASKS" />
<uses-permission android:name="android.permission.DUMP" />
<uses-permission android:name="android.permission.PACKAGE_USAGE_STATS" />
<uses-permission android:name="android.permission.QUERY_ALL_PACKAGES" />
```

#### **권한 요청 플로우**
```dart
class PermissionManager {
  Future<bool> requestAllPermissions() async {
    // 1. USAGE_STATS 권한 (설정 앱으로 이동)
    // 2. SYSTEM_ALERT_WINDOW 권한
    // 3. 루트 권한 확인 (선택사항)
  }
}
```

### **2. 메모리 데이터 수집**

#### **Native Bridge Implementation**
```kotlin
// Android Native (MainActivity.kt)
class MemoryCollector {
    fun getAppMemoryInfo(packageName: String): MemoryInfo {
        val activityManager = getSystemService(ACTIVITY_SERVICE) as ActivityManager
        val processes = activityManager.runningAppProcesses
        
        // 대상 앱의 PID 찾기
        val targetPid = findPidByPackage(packageName)
        
        // 메모리 정보 수집
        return collectDetailedMemoryInfo(targetPid)
    }
    
    private fun collectDetailedMemoryInfo(pid: Int): MemoryInfo {
        val debugMemoryInfo = Debug.MemoryInfo()
        Debug.getMemoryInfo(arrayOf(debugMemoryInfo))
        
        return MemoryInfo(
            pss = debugMemoryInfo.totalPss,
            privateClean = debugMemoryInfo.totalPrivateClean,
            privateDirty = debugMemoryInfo.totalPrivateDirty,
            sharedClean = debugMemoryInfo.totalSharedClean,
            sharedDirty = debugMemoryInfo.totalSharedDirty
        )
    }
}
```

#### **Flutter Channel Integration**
```dart
class MemoryDataCollector {
  static const platform = MethodChannel('com.umld/memory');
  
  Future<AppMemoryInfo> getAppMemory(String packageName) async {
    try {
      final result = await platform.invokeMethod('getAppMemoryInfo', {
        'packageName': packageName,
      });
      
      return AppMemoryInfo.fromMap(result);
    } catch (e) {
      throw MemoryCollectionException('Failed to collect memory data: $e');
    }
  }
}
```

### **3. 앱 유형 감지**

#### **앱 프레임워크 자동 감지**
```dart
enum AppFramework { native, flutter, reactNative, cordova, xamarin, unity, unknown }

class AppFrameworkDetector {
  Future<AppFramework> detectFramework(String packageName) async {
    final packageInfo = await PackageManager.getPackageInfo(packageName);
    
    // APK 내부 파일 분석
    if (await hasFlutterAssets(packageName)) return AppFramework.flutter;
    if (await hasReactNativeBundle(packageName)) return AppFramework.reactNative;
    if (await hasCordovaConfig(packageName)) return AppFramework.cordova;
    
    return AppFramework.native;
  }
  
  Future<bool> hasFlutterAssets(String packageName) async {
    // flutter_assets 폴더 존재 여부 확인
    return await checkAssetPath(packageName, "flutter_assets/");
  }
}
```

---

## 🎨 **UI/UX 설계**

### **메인 화면 구성** (현재 MemoryLeakTestWidget 기반)

#### **1. 앱 선택 화면**
```dart
class AppSelectorScreen extends StatefulWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Memory Leak Detector')),
      body: Column(
        children: [
          // 검색 바
          SearchBar(onSearch: _filterApps),
          
          // 앱 목록 (현재 UI 스타일 유지)
          Expanded(
            child: ListView.builder(
              itemBuilder: (context, index) => AppTile(
                app: _filteredApps[index],
                onTap: _startMonitoring,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
```

#### **2. 모니터링 화면** (현재 MemoryLeakTestWidget 재활용)
```dart
class UniversalMonitoringScreen extends StatefulWidget {
  final String targetPackage;
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // 타겟 앱 정보
          TargetAppHeader(package: targetPackage),
          
          // 메모리 차트 (현재 MemoryChartPainter 활용)
          Expanded(
            flex: 2,
            child: UniversalMemoryChart(
              snapshots: _memorySnapshots,
              appType: _detectedFramework,
            ),
          ),
          
          // 메모리 상태 정보 (현재 UI 재사용)
          MemoryStatusCard(status: _currentStatus),
          
          // 컨트롤 버튼들 (현재 디자인 유지)
          ControlButtonsRow(
            onStart: _startMonitoring,
            onStop: _stopMonitoring,
            onReport: _generateReport,
          ),
        ],
      ),
    );
  }
}
```

---

## 📊 **데이터 모델**

### **메모리 정보 모델**
```dart
class AppMemoryInfo {
  final String packageName;
  final AppFramework framework;
  final DateTime timestamp;
  final int pss;           // KB
  final int privateClean;  // KB
  final int privateDirty;  // KB
  final int sharedClean;   // KB
  final int sharedDirty;   // KB
  final int heapSize;      // KB
  final int heapAllocated; // KB
  final int heapFree;      // KB
  final int nativeHeap;    // KB
  final int graphics;      // KB
  final int stack;         // KB
  final int code;          // KB
  final int others;        // KB
  
  double get totalMemory => (pss / 1024.0); // MB
  bool get hasMemoryLeak => // 누수 판단 로직
}
```

### **누수 패턴 분석**
```dart
class MemoryLeakPattern {
  final LeakType type;
  final double severity;    // 0.0 ~ 1.0
  final Duration detected; 
  final String description;
  final List<String> recommendations;
  
  enum LeakType {
    continuousGrowth,    // 지속적 증가
    suddenSpike,         // 급격한 증가  
    memoryFragmentation, // 메모리 파편화
    nativeMemoryLeak,    // 네이티브 누수
    bitmapLeak,          // 비트맵 누수
    listenerLeak,        // 리스너 누수
  }
}
```

---

## 🚀 **개발 로드맵**

### **Phase 1: 기반 구축 (2주)**
- [x] 현재 MemoryLeakDetector 분석
- [ ] Android Native Bridge 개발
- [ ] 기본 권한 시스템 구현
- [ ] 앱 목록 스캐닝 기능

### **Phase 2: 핵심 기능 (3주)**
- [ ] 외부 앱 메모리 모니터링
- [ ] 앱 프레임워크 감지 로직
- [ ] 메모리 누수 패턴 분석 알고리즘
- [ ] 현재 UI 컴포넌트 이식

### **Phase 3: 고급 기능 (2주)**
- [ ] 다중 앱 동시 모니터링
- [ ] 보고서 생성 시스템
- [ ] 데이터 내보내기 기능
- [ ] 성능 최적화

### **Phase 4: 배포 준비 (1주)**
- [ ] 베타 테스팅
- [ ] 문서화 완료
- [ ] 구글 플레이 스토어 등록

---

## 🔐 **보안 및 개인정보**

### **데이터 보호**
- 모든 메모리 데이터는 로컬에만 저장
- 앱별 데이터 암호화
- 사용자 동의 하에만 데이터 수집
- 개인정보 미포함 메모리 통계만 수집

### **권한 최소화**
```dart
class PermissionHandler {
  // 필요한 최소 권한만 요청
  Future<void> requestMinimalPermissions() async {
    final requiredPermissions = [
      Permission.systemAlertWindow,    // 오버레이 표시용
      Permission.packageUsageStats,    // 앱 사용 통계
    ];
    
    // 루트 권한은 선택사항으로 처리
    final optionalPermissions = [
      Permission.dump,                 // 상세 메모리 정보
    ];
  }
}
```

---

## 📈 **비즈니스 모델**

### **수익화 방안**
1. **Freemium Model**: 기본 기능 무료, 고급 분석 유료
2. **개발자 도구**: 앱 개발사에 B2B 라이선스 판매
3. **광고 모델**: 비침입적 배너 광고

### **타겟 사용자**
- 📱 **일반 사용자**: 스마트폰 최적화 목적
- 👨‍💻 **앱 개발자**: 메모리 누수 디버깅 도구
- 🏢 **QA 팀**: 앱 품질 검증 도구
- 📊 **성능 분석가**: 앱 성능 벤치마킹

---

## 🛠️ **개발 환경 설정**

### **프로젝트 구조**
```
universal_memory_leak_detector/
├── android/                 # Android Native 코드
│   ├── app/src/main/kotlin/
│   │   └── MemoryCollector.kt
│   └── build.gradle
├── lib/
│   ├── core/
│   │   ├── memory_detector.dart
│   │   ├── app_scanner.dart
│   │   └── framework_detector.dart
│   ├── ui/
│   │   ├── app_selector_screen.dart
│   │   ├── monitoring_screen.dart
│   │   └── widgets/
│   │       ├── memory_chart.dart      # 현재 차트 이식
│   │       └── memory_status_card.dart
│   └── services/
│       ├── permission_manager.dart
│       └── report_generator.dart
└── pubspec.yaml
```

### **필수 의존성**
```yaml
dependencies:
  flutter:
    sdk: flutter
  permission_handler: ^11.0.0
  device_apps: ^2.2.0
  path_provider: ^2.1.0
  sqflite: ^2.3.0
  share_plus: ^7.2.0
  pdf: ^3.10.0
  fl_chart: ^0.64.0          # 차트 라이브러리
```

---

## 🧪 **테스트 전략**

### **단위 테스트**
```dart
class MemoryDetectorTest {
  void testMemoryLeakDetection() {
    // 메모리 누수 감지 알고리즘 테스트
  }
  
  void testFrameworkDetection() {
    // 앱 프레임워크 감지 정확도 테스트
  }
}
```

### **통합 테스트**
- 다양한 앱 유형별 메모리 모니터링 검증
- 권한 시나리오 테스트
- 대용량 데이터 처리 성능 테스트

---

## 📄 **라이선스 및 배포**

### **오픈소스 컴포넌트**
- 현재 MemoryLeakDetector 코드는 MIT 라이선스 적용
- UI 컴포넌트는 Apache 2.0 라이선스

### **상용 배포**
- Google Play Store 배포
- 엔터프라이즈 라이선스 별도 제공
- API 사용 가이드 문서 제공

---

## 🎯 **성공 지표 (KPI)**

1. **기술적 지표**
   - 메모리 누수 탐지 정확도: 95% 이상
   - 앱 프레임워크 감지 정확도: 90% 이상
   - 모니터링 오버헤드: 5MB 이하

2. **사용자 지표**
   - DAU (일일 활성 사용자): 10,000명
   - 앱 스토어 평점: 4.5점 이상
   - 사용자 리텐션: 30% (1개월)

---

## 📞 **연락처 및 지원**

- **개발팀**: UMLD Development Team
- **이메일**: support@umld-app.com
- **GitHub**: https://github.com/umld/universal-memory-leak-detector
- **문서**: https://docs.umld-app.com

---

*이 문서는 현재 구현된 MemoryLeakTestWidget과 MemoryLeakDetector를 기반으로 작성되었으며, 실제 개발 시 세부사항은 조정될 수 있습니다.*
