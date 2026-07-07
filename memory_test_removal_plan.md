# 📱 메모리 누수 테스트 기능 제거 작업 계획

## 🎯 **제거 대상 파일 및 기능**

### **완전 제거 대상**
1. `lib/widgets/memory_leak_test_widget.dart` - 메모리 테스트 UI 위젯
2. `lib/services/memory_leak_detector.dart` - 메모리 누수 감지 서비스
3. HomeScreen의 🐛 버튼 및 관련 기능

### **유지 대상 (성능 최적화용)**
1. `lib/services/app_memory_manager.dart` - 앱 자체 메모리 최적화
2. `lib/services/app_lifecycle_memory_manager.dart` - 앱 생명주기 메모리 관리
3. ProGuard 메모리 최적화 규칙

---

## 🔧 **제거 작업 단계**

### **1단계: HomeScreen 정리**
- memory_leak_test_widget.dart import 제거
- 🐛 버튼 및 관련 기능 제거
- 메모리 테스트 관련 코드 정리

### **2단계: 파일 제거**
- memory_leak_test_widget.dart 삭제
- memory_leak_detector.dart 삭제

### **3단계: 검증**
- 빌드 에러 확인 및 수정
- 앱 정상 작동 확인

---

*이 작업을 진행하시겠습니까?*
