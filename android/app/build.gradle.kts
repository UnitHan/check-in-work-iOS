import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// 키 저장소 설정 로드
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.qabulls.attendance.attendance_app"
    compileSdk = 36  // 최신 SDK 버전으로 업데이트
    ndkVersion = "27.0.12077973"  // 최신 NDK 버전으로 업데이트

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = "11"
        freeCompilerArgs = freeCompilerArgs + listOf(
            "-Xjvm-default=all",
            "-Xsuppress-version-warnings"
        )
    }

    // 경고 메시지 억제 설정
    tasks.withType<JavaCompile> {
        options.compilerArgs.addAll(listOf("-Xlint:-options", "-Xlint:-deprecation"))
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.qabulls.attendance.attendance_app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 23  // Flutter Naver Map 요구사항에 맞춰 23으로 변경
        targetSdk = 36  // 타겟 SDK 버전 업데이트
        versionCode = 1
        versionName = "1.0.0"
        
        // Android 14 특화 설정
        multiDexEnabled = true
        
        // Android 15 16KB 페이지 크기 대응
        testInstrumentationRunnerArguments["androidx.benchmark.suppressErrors"] = "EMULATOR"
        
        // Android 14 메모리 최적화 설정
        renderscriptTargetApi = 23
        renderscriptSupportModeEnabled = false
        
        // 메모리 최적화를 위한 매니페스트 플레이스홀더
        manifestPlaceholders["largeHeap"] = "true"
        
        // Android 14 네이티브 라이브러리 최적화 + 16KB 페이지 대응
        ndk {
            abiFilters += listOf("arm64-v8a", "armeabi-v7a")
            // 16KB 페이지 크기 대응을 위한 설정
            debugSymbolLevel = "SYMBOL_TABLE"
        }
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }

    buildTypes {
        debug {
            isMinifyEnabled = false
            isShrinkResources = false
            isDebuggable = true
        }
        release {
            // 릴리스 빌드 서명 설정
            signingConfig = signingConfigs.getByName("release")
            
            // 2단계: 코드 난독화 + 리소스 축소 활성화
            isMinifyEnabled = true
            isShrinkResources = true  // 리소스 축소 활성화
            isDebuggable = false
            
            // ProGuard 규칙 적용
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

dependencies {
    implementation("androidx.appcompat:appcompat:1.6.1")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")
}

flutter {
    source = "../.."
}
