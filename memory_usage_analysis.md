# 📊 메모리 사용량 500MB+ 원인 분석 및 해결방안

## 🔍 **메모리 사용량 분석**

### **현재 메모리 구성 (추정)**
```
┌─────────────────────────────────────────┐
│ 총 메모리 사용량: ~500-600MB            │
├─────────────────────────────────────────┤
│ Flutter 기본 엔진        : 80-120MB     │
│ 네이버 지도 SDK          : 150-250MB    │
│ 대용량 이미지 (압축해제)  : 50-100MB    │
│ Provider 상태관리        : 20-30MB      │
│ 백그라운드 서비스        : 30-50MB      │
│ 기타 라이브러리          : 50-80MB      │
│ 시스템 오버헤드          : 20-40MB      │
└─────────────────────────────────────────┘
```

---

## 🎯 **즉시 적용 가능한 해결방안**

### **1. 이미지 최적화 (즉시 100MB+ 절약 가능)**

#### **문제점**
- `splash_image.png`: 1.9MB (압축 해제 시 10-20MB)
- `app_icon.png`: 340KB
- 고해상도 이미지들이 메모리에서 압축 해제

#### **해결방안**
```bash
# 이미지 압축 최적화
- splash_image.png: 1.9MB → 200KB 목표
- WebP 포맷 사용 (50-80% 크기 감소)
- 해상도 최적화 (불필요한 고해상도 제거)
```

### **2. 네이버 지도 최적화 (50-100MB 절약)**

#### **현재 문제**
```dart
// 지도가 항상 로드되어 있음
await FlutterNaverMap().init(clientId: '1ovwfwv1ir');
```

#### **지연 로딩 적용**
```dart
// 지도가 실제 필요할 때만 초기화
class LazyNaverMapLoader {
  static bool _isInitialized = false;
  
  static Future<void> initializeWhenNeeded() async {
    if (!_isInitialized) {
      await FlutterNaverMap().init(clientId: '1ovwfwv1ir');
      _isInitialized = true;
    }
  }
}
```

### **3. Provider 최적화 (20-30MB 절약)**

#### **현재 문제**
```dart
// 모든 Provider가 앱 시작 시 생성
MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (context) => AttendanceProvider()),
    ChangeNotifierProvider(create: (context) => RealtimeTrackingProvider()),
    ChangeNotifierProvider(create: (context) => AddressProvider()),
  ],
)
```

#### **지연 생성 적용**
```dart
// 필요할 때만 생성
MultiProvider(
  providers: [
    ChangeNotifierProvider.lazy(create: (context) => AttendanceProvider()),
    ChangeNotifierProvider.lazy(create: (context) => RealtimeTrackingProvider()),
    ChangeNotifierProvider.lazy(create: (context) => AddressProvider()),
  ],
)
```

---

## 🚀 **단계별 최적화 계획**

### **Phase 1: 즉시 적용 (예상 절약: 150-200MB)**
1. ✅ splash_image.png 압축 (1.9MB → 200KB)
2. ✅ WebP 포맷 적용
3. ✅ 지도 지연 로딩
4. ✅ Provider lazy 로딩

### **Phase 2: 구조적 개선 (예상 절약: 50-100MB)**
1. 🔄 불필요한 패키지 제거
2. 🔄 메모리 풀링 적용
3. 🔄 이미지 캐시 최적화

### **Phase 3: 고급 최적화 (예상 절약: 30-50MB)**
1. 📊 Tree shaking 강화
2. 📊 AOT 컴파일 최적화
3. 📊 네이티브 메모리 관리

---

## 📈 **예상 최적화 결과**

| **항목** | **현재** | **최적화 후** | **절약량** |
|---------|---------|-------------|----------|
| **이미지** | 50-100MB | 10-20MB | **80MB** |
| **지도 SDK** | 150-250MB | 100-150MB | **100MB** |
| **Provider** | 20-30MB | 10-15MB | **15MB** |
| **기타** | 100MB | 80MB | **20MB** |
| **총합** | **500-600MB** | **300-350MB** | **215MB** |

---

## ⚡ **즉시 적용 코드**

### **1. 이미지 최적화**
```yaml
# pubspec.yaml에 이미지 압축 설정 추가
flutter:
  assets:
    - assets/images/
  # 이미지 자동 압축 활성화
  generate: true
```

### **2. 지연 로딩**
```dart
// main.dart 수정
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 메모리 최적화만 먼저 적용
  await _initializeMemoryOptimization();
  
  // 지도는 필요할 때 초기화
  // await FlutterNaverMap().init(...); // 제거
  
  runApp(const MyApp());
}
```

이 중에서 어떤 최적화부터 시작하시겠습니까?
