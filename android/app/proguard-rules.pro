# ========================================
# 경고 메시지 억제 규칙
# ========================================

# deprecated API 경고 억제
-dontwarn java.lang.invoke.**
-dontwarn javax.**
-dontwarn sun.**
-dontwarn org.apache.**

# 컴파일 경고 무시
-ignorewarnings

# FrameEvents 로그 억제 (Android HWUI 버그 - 네이버 지도 관련)
-assumenosideeffects class android.util.Log {
    public static int e(java.lang.String, java.lang.String);
    public static int w(java.lang.String, java.lang.String);
}

# 네이버 지도 렌더링 최적화
-keep class naver.maps.** { *; }
-keep class com.naver.maps.** { *; }
-dontwarn naver.maps.**
-dontwarn com.naver.maps.**

# 네이버 지도 Surface 관련 클래스 보존
-keep class * extends android.view.SurfaceView { *; }
-keep class * extends android.view.TextureView { *; }
-dontwarn android.graphics.SurfaceTexture

# ========================================
# 메모리 사용량 최적화 규칙
# ========================================

# 메모리 관련 Android 클래스 보존
-keep class android.app.ActivityManager { *; }
-keep class android.app.ActivityManager$MemoryInfo { *; }
-keep class android.os.Debug { *; }
-keep class android.os.Debug$MemoryInfo { *; }
-keep class java.lang.Runtime { *; }

# 앱 메모리 관리자 보존
-keep class com.qabulls.attendance.attendance_app.MainActivity { *; }

# 메모리 효율을 위한 최적화 설정
-optimizations !code/simplification/arithmetic,!field/*,!class/merging/*
-optimizations !code/allocation/variable
-optimizations !code/simplification/string

# 사용하지 않는 리소스 적극 제거
-dontshrink
-dontoptimize

# 메모리 관련 속성 보존
-keepattributes RuntimeVisibleAnnotations
-keepattributes RuntimeInvisibleAnnotations
-keepattributes RuntimeVisibleParameterAnnotations
-keepattributes RuntimeInvisibleParameterAnnotations
-keepattributes EnclosingMethod
-keepattributes InnerClasses
-keepattributes Signature

# 메모리 누수 방지를 위한 네이티브 메서드 보존
-keepnames class * {
    native <methods>;
}

# ========================================
# Flutter 기본 보존 규칙
# ========================================
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.embedding.** { *; }

# Flutter JNI
-keepclassmembers class * {
    @io.flutter.embedding.engine.systemchannels.** <methods>;
}

# ========================================
# Google Play Core (Flutter가 자동 참조하는 클래스들)
# ========================================
-dontwarn com.google.android.play.core.**
-keep class com.google.android.play.core.** { *; }

# ========================================
# 네이버 맵 SDK 및 HTTP 연결 최적화
# ========================================
-keep class com.naver.maps.** { *; }
-keep class com.navercorp.nid.** { *; }
-dontwarn com.naver.maps.**

# OkHttp (네이버 맵에서 사용) - 연결 누수 방지
-keep class okhttp3.** { *; }
-keep class okio.** { *; }
-dontwarn okhttp3.**
-dontwarn okio.**

# OkHttp 연결 관리 클래스 보존
-keep class okhttp3.ConnectionPool { *; }
-keep class okhttp3.internal.connection.** { *; }

# 네이버 SDK HTTP 연결 관리
-keep class com.navercorp.** { *; }
-dontwarn com.navercorp.**

# ========================================
# Geolocator (위치 서비스)
# ========================================
-keep class com.baseflow.geolocator.** { *; }
-keep class com.google.android.gms.location.** { *; }
-dontwarn com.baseflow.geolocator.**

# ========================================
# Permission Handler
# ========================================
-keep class com.baseflow.permissionhandler.** { *; }
-dontwarn com.baseflow.permissionhandler.**

# ========================================
# Background Service
# ========================================
-keep class id.flutter.flutter_background_service.** { *; }
-dontwarn id.flutter.flutter_background_service.**

# ========================================
# Shared Preferences
# ========================================
-keep class io.flutter.plugins.sharedpreferences.** { *; }
-dontwarn io.flutter.plugins.sharedpreferences.**

# ========================================
# Local Notifications
# ========================================
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-dontwarn com.dexterous.flutterlocalnotifications.**

# ========================================
# HTTP 통신 최적화
# ========================================
-keep class io.flutter.plugins.** { *; }
-keep class java.net.** { *; }
-keep class javax.net.ssl.** { *; }

# ========================================
# hiddenapi 경고 억제 (Android 내부 API) - 강화
# ========================================
-dontwarn sun.misc.**
-dontwarn java.lang.invoke.**
-dontwarn j$.util.**
-dontwarn dalvik.system.**
-dontwarn java.util.Collections$SynchronizedCollection
-dontwarn java.util.Collections$SynchronizedSet

# Collections 클래스 보존 (hiddenapi 접근용)
-keep class java.util.Collections { *; }
-keep class java.util.Collections$* { *; }
-keep class j$.util.DesugarCollections { *; }

# ========================================
# Gralloc 및 그래픽 관련 에러 억제 - 강화
# ========================================
-dontwarn android.graphics.**
-keep class android.graphics.** { *; }

# FrameEvents 및 렌더링 관련
-dontwarn android.view.FrameEvents
-dontwarn android.media.ImageReader
-keep class android.view.** { *; }
-keep class android.media.ImageReader { *; }

# ========================================
# 일반적인 Android 보존 규칙
# ========================================
-keepattributes Signature,RuntimeVisibleAnnotations,AnnotationDefault,InnerClasses,EnclosingMethod

# Enum 클래스 보존
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# WebView 인터페이스 보존
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}

# Parcelable 구현체 보존
-keep class * implements android.os.Parcelable {
    public static final android.os.Parcelable$Creator *;
}

# Serializable 보존
-keepclassmembers class * implements java.io.Serializable {
    static final long serialVersionUID;
    private static final java.io.ObjectStreamField[] serialPersistentFields;
    !static !transient <fields>;
    private void writeObject(java.io.ObjectOutputStream);
    private void readObject(java.io.ObjectInputStream);
    java.lang.Object writeReplace();
    java.lang.Object readResolve();
}

# ========================================
# 성능 최적화 설정 (단계별 적용)
# ========================================
-optimizationpasses 3  # 5에서 3으로 낮춤 (안정성)
-allowaccessmodification
-mergeinterfacesaggressively

# ========================================
# 디버깅을 위한 라인 넘버 보존 (첫 번째 단계에서는 유지)
# ========================================
-keepattributes SourceFile,LineNumberTable

# ========================================
# 프로젝트별 클래스 보존 (필요시 주석 해제)
# ========================================
# -keep class com.qabulls.attendance.attendance_app.** { *; }
