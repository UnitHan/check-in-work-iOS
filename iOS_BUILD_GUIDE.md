# iOS 빌드를 위한 설정 가이드

## 📱 iOS 빌드 준비 사항

### 1. 필요한 도구들
- Xcode (최신 버전)
- Flutter SDK (현재 프로젝트와 동일한 버전)
- iOS 개발자 계정 (App Store 배포용)

### 2. 프로젝트 설정

#### iOS 앱 설정 (Info.plist)
```xml
<!-- 위치 권한 설정 -->
<key>NSLocationWhenInUseUsageDescription</key>
<string>출근 체크를 위해 현재 위치가 필요합니다.</string>
<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>출근 체크를 위해 위치 정보가 필요합니다.</string>

<!-- 네트워크 권한 -->
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
</dict>
```

#### 번들 ID 설정
- Bundle Identifier: `com.qabulls.attendance.attendanceApp`
- Display Name: `출근하자`
- Version: `1.0.0`

### 3. Naver Map SDK iOS 설정

#### Podfile 설정
```ruby
platform :ios, '12.0'

target 'Runner' do
  use_frameworks!
  use_modular_headers!
  
  flutter_install_all_ios_pods File.dirname(File.realpath(__FILE__))
end
```

#### Info.plist에 NaverMap Client ID 추가
```xml
<key>NaverMapClientId</key>
<string>YOUR_NAVER_MAP_CLIENT_ID</string>
```

### 4. 빌드 명령어

#### iOS 디버그 빌드
```bash
cd c:\iOS22\attendance_app
flutter build ios --debug
```

#### iOS 릴리즈 빌드
```bash
cd c:\iOS22\attendance_app
flutter build ios --release
```

#### iOS 아카이브 (App Store 업로드용)
```bash
cd c:\iOS22\attendance_app
flutter build ipa --release
```

### 5. 코드 서명 설정
1. Xcode에서 `ios/Runner.xcworkspace` 열기
2. Runner 프로젝트 선택 → Signing & Capabilities
3. Team 선택 및 Bundle Identifier 확인
4. Provisioning Profile 설정

### 6. 앱 아이콘 설정
- `ios/Runner/Assets.xcassets/AppIcon.appiconset/` 폴더에 아이콘 파일들 교체
- 필요한 크기: 20x20, 29x29, 40x40, 58x58, 60x60, 76x76, 80x80, 87x87, 120x120, 152x152, 167x167, 180x180, 1024x1024

### 7. 스플래시 화면 설정
- `ios/Runner/Assets.xcassets/LaunchImage.imageset/` 폴더에 스플래시 이미지 교체
- LaunchScreen.storyboard 확인

### 8. 권한 설정 확인
- 위치 서비스: 필수
- 네트워크 접근: 필수
- 백그라운드 실행: 선택적

### 9. 테스트 절차
1. iOS 시뮬레이터에서 테스트
2. 실제 iOS 기기에서 테스트
3. 본인인증 시스템 테스트
4. 지도 표시 및 위치 기능 테스트
5. 출퇴근 기능 테스트

### 10. 배포 준비
1. App Store Connect에서 앱 등록
2. 앱 메타데이터 설정
3. 스크린샷 및 설명 준비
4. TestFlight를 통한 베타 테스트

## 🚀 빌드 스크립트

### 전체 빌드 스크립트 (build_all.sh)
```bash
#!/bin/bash

echo "🏗️  Flutter 출근앱 빌드 시작"

# Clean
flutter clean

# Get dependencies  
flutter pub get

# Android Release APK
echo "📱 Android APK 빌드 중..."
flutter build apk --release

# iOS Release IPA (macOS에서만)
if [[ "$OSTYPE" == "darwin"* ]]; then
    echo "🍎 iOS IPA 빌드 중..."
    flutter build ipa --release
fi

echo "✅ 빌드 완료!"
echo "📁 APK 위치: build/app/outputs/flutter-apk/app-release.apk"
echo "📁 IPA 위치: build/ios/ipa/attendance_app.ipa"
```

## 📋 체크리스트

### iOS 빌드 전 확인사항
- [ ] Xcode 최신 버전 설치
- [ ] Flutter Doctor 확인 (`flutter doctor`)  
- [ ] iOS 개발자 계정 로그인
- [ ] Bundle ID 설정
- [ ] 코드 서명 설정
- [ ] NaverMap Client ID 설정
- [ ] 권한 설정 확인
- [ ] 앱 아이콘 준비
- [ ] 스플래시 이미지 준비

### 릴리즈 전 테스트
- [ ] 본인인증 기능
- [ ] 지도 표시 
- [ ] 위치 추적
- [ ] 출퇴근 기록
- [ ] 설정 메뉴
- [ ] 다크모드 지원
- [ ] 다양한 화면 크기

## 🔧 문제 해결

### 일반적인 문제들
1. **CocoaPods 오류**: `cd ios && pod install --repo-update`
2. **권한 오류**: Info.plist에서 권한 설명 확인
3. **빌드 오류**: `flutter clean && flutter pub get`
4. **서명 오류**: Xcode에서 Team 및 Certificate 확인

## 📞 연락처
- 개발자: 한단원
- 회사: BULLS
- 앱명: 출근하자