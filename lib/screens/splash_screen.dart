import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'home_screen.dart';
import 'identity_verification_screen.dart';
import '../providers/app_state_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _animationController.forward();

    // 인증 상태 확인 후 적절한 화면으로 이동
    _initializeApp();
  }

  /// 앱 초기화 및 인증 상태 확인
  Future<void> _initializeApp() async {
    try {
      print('🚀 앱 초기화 시작');
      
      // 최소 스플래시 시간 (2초)
      await Future.delayed(const Duration(seconds: 2));
      
      if (!mounted) return;

      // AppStateProvider 가져오기
      final appStateProvider = context.read<AppStateProvider>();
      
      print('🔍 앱 상태 확인 중...');
      await appStateProvider.initializeAppState();
      
      if (!mounted) return;

      // 인증 상태에 따른 화면 이동
      if (appStateProvider.isVerified) {
        print('✅ 인증 완료 -> 홈 화면으로 이동');
        _navigateToHome();
      } else {
        print('❌ 인증 필요 -> 인증 화면으로 이동');
        _navigateToVerification();
      }
      
    } catch (e) {
      print('❌ 앱 초기화 오류: $e');
      
      // 오류 발생 시 인증 화면으로 이동 (안전한 기본값)
      if (mounted) {
        _navigateToVerification();
      }
    }
  }

  /// 홈 화면으로 이동
  void _navigateToHome() {
    if (!mounted) return;
    
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  /// 인증 화면으로 이동
  void _navigateToVerification() {
    if (!mounted) return;
    
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (builderContext) => IdentityVerificationScreen(
          onVerificationComplete: () async {
            // Provider에서 인증 완료 처리 (builderContext 사용)
            final appStateProvider = Provider.of<AppStateProvider>(
              builderContext,
              listen: false,
            );
            await appStateProvider.markVerificationComplete();

            await Future.delayed(const Duration(milliseconds: 100));

            // Global Navigator 사용 (builderContext 사용)
            Navigator.of(builderContext, rootNavigator: true).pushReplacement(
              MaterialPageRoute(builder: (_) => const HomeScreen()),
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEAD9C4), // Sand Beige 배경색
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/new_splash_image.png'),
            fit: BoxFit.cover, // 화면에 꽉차게 표시
            filterQuality: FilterQuality.high,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(flex: 2),
                // 중앙에 앱 타이틀 표시
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(
                        0xFFFFFFFF,
                      ), // 흰색 배경
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(
                          0xFF1E3A8A,
                        ), // 진한 파란색 테두리
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF000000).withValues(alpha: 0.3),
                          blurRadius: 10,
                          spreadRadius: 2,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Text(
                      '출근하자',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E2E2E), // 진한 회색 텍스트
                        shadows: [
                          Shadow(
                            offset: Offset(0, 2),
                            blurRadius: 4,
                            color: Color(0xFFFFFFFF), // 흰색 그림자로 가독성 향상
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const Spacer(flex: 3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}