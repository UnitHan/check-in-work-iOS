# 출근시러 앱 이미지 설정 가이드

## 필요한 이미지 파일들

### 1. 앱 아이콘 (app_icon.png)
- 위치: `assets/icons/app_icon.png`
- 크기: 1024x1024 픽셀 (정사각형)
- 형식: PNG
- 설명: 두 번째 첨부 이미지 (둥근 모서리의 고양이 아이콘)

### 2. 스플래시 이미지 (splash_image.png)
- 위치: `assets/images/splash_image.png`
- 크기: 자유 (권장: 1024x1024 이상)
- 형식: PNG
- 설명: 첫 번째 첨부 이미지 (세로형 스플래시 화면)

## 설정 단계

1. 첨부해주신 두 이미지를 다음 위치에 저장:
   - 첫 번째 이미지 → `assets/images/splash_image.png`
   - 두 번째 이미지 → `assets/icons/app_icon.png`

2. 터미널에서 다음 명령어 실행:
   ```
   flutter pub get
   flutter pub run flutter_launcher_icons
   flutter pub run flutter_native_splash:create
   ```

3. 앱 빌드 및 테스트:
   ```
   flutter run
   ```

## 현재 설정된 내용

- **Splash Screen**: 베이지색 배경 (#F5EFE7)에 고양이 이미지와 "출근시러" 텍스트
- **App Icon**: 둥근 모서리의 고양이 아이콘
- **색상 테마**: 베이지/갈색 계열로 이미지와 조화롭게 설정

이미지 파일들을 올바른 위치에 저장한 후 위의 명령어들을 실행하시면 앱 아이콘과 스플래시 화면이 정상적으로 적용됩니다.
