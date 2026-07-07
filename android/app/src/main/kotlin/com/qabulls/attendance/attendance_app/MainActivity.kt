package com.qabulls.attendance.attendance_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.app.ActivityManager
import android.content.Context
import android.os.Debug
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import java.lang.Runtime

class MainActivity : FlutterActivity() {
    private val MEMORY_CHANNEL = "com.qabulls.attendance/memory"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // FrameEvents 에러 방지를 위한 하드웨어 가속 최적화
        try {
            window.setFlags(
                WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED,
                WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED
            )
        } catch (e: Exception) {
            // 하드웨어 가속 설정 실패 시 무시
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, MEMORY_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getMemoryInfo" -> {
                    val memoryInfo = getMemoryInfo()
                    result.success(memoryInfo)
                }
                "getMemoryClass" -> {
                    val memoryClass = getMemoryClass()
                    result.success(memoryClass)
                }
                "getLargeMemoryClass" -> {
                    val largeMemoryClass = getLargeMemoryClass()
                    result.success(largeMemoryClass)
                }
                "isLowRamDevice" -> {
                    val isLowRam = isLowRamDevice()
                    result.success(isLowRam)
                }
                "getMemoryThresholds" -> {
                    val thresholds = getMemoryThresholds()
                    result.success(thresholds)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun getMemoryInfo(): Map<String, Any> {
        val runtime = Runtime.getRuntime()
        val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val memoryInfo = ActivityManager.MemoryInfo()
        activityManager.getMemoryInfo(memoryInfo)
        
        // Debug 메모리 정보
        val debugMemoryInfo = Debug.MemoryInfo()
        Debug.getMemoryInfo(debugMemoryInfo)
        
        // 프로세스 메모리 정보
        val processMemoryInfo = activityManager.getProcessMemoryInfo(intArrayOf(android.os.Process.myPid()))
        val myMemoryInfo = if (processMemoryInfo.isNotEmpty()) processMemoryInfo[0] else debugMemoryInfo
        
        return mapOf(
            "heapSize" to (runtime.totalMemory() / 1024.0 / 1024.0), // MB
            "heapUsed" to ((runtime.totalMemory() - runtime.freeMemory()) / 1024.0 / 1024.0), // MB
            "heapFree" to (runtime.freeMemory() / 1024.0 / 1024.0), // MB
            "maxHeap" to (runtime.maxMemory() / 1024.0 / 1024.0), // MB
            "externalSize" to (myMemoryInfo.getTotalPss() / 1024.0), // MB (PSS)
            "rssSize" to (myMemoryInfo.getTotalPrivateDirty() / 1024.0), // MB (Private Dirty)
            "nativeHeap" to (debugMemoryInfo.nativePrivateDirty / 1024.0), // MB
            "deviceTotalMemory" to (memoryInfo.totalMem / 1024.0 / 1024.0), // MB
            "deviceAvailableMemory" to (memoryInfo.availMem / 1024.0 / 1024.0), // MB
            "deviceLowMemory" to memoryInfo.lowMemory,
            "timestamp" to System.currentTimeMillis(),
            "androidVersion" to Build.VERSION.SDK_INT,
            "isAndroid14Plus" to (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE)
        )
    }

    private fun getMemoryClass(): Int {
        val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        return activityManager.memoryClass
    }

    private fun getLargeMemoryClass(): Int {
        val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        return activityManager.largeMemoryClass
    }

    private fun isLowRamDevice(): Boolean {
        val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT) {
            activityManager.isLowRamDevice
        } else {
            false
        }
    }

    private fun getMemoryThresholds(): Map<String, Any> {
        val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val memoryInfo = ActivityManager.MemoryInfo()
        activityManager.getMemoryInfo(memoryInfo)

        return mapOf(
            "memoryClass" to activityManager.memoryClass,
            "largeMemoryClass" to activityManager.largeMemoryClass,
            "isLowRamDevice" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT) {
                activityManager.isLowRamDevice
            } else false,
            "threshold" to memoryInfo.threshold,
            "availableMemory" to (memoryInfo.availMem / 1024.0 / 1024.0), // MB
            "totalMemory" to (memoryInfo.totalMem / 1024.0 / 1024.0), // MB
            "lowMemoryFlag" to memoryInfo.lowMemory,
            "androidVersion" to Build.VERSION.SDK_INT,
            "deviceModel" to Build.MODEL,
            "deviceManufacturer" to Build.MANUFACTURER
        )
    }
}
