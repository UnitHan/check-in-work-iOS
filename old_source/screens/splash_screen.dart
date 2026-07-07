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
    _checkAuthenticationAndNavigate();
  }

  /// 인증 상태 확인 후 네비게이션
  Future<void> _checkAuthenticationAndNavigate() async {
    // 최소 3초 스플래시 표시
    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;

    try {
      print('🚀 SplashScreen: 인증 상태 확인 시작');
      final appStateProvider = Provider.of<AppStateProvider>(
        context,
        listen: false,
      );
      print('📱 SplashScreen: AppStateProvider 획득 완료');

      // 앱 상태가 로딩 중이면 대기
      while (appStateProvider.isLoading) {
        await Future.delayed(const Duration(milliseconds: 100));
        if (!mounted) return;
      }

      // 에러가 있으면 홈으로 이동 (기본 동작)
      if (appStateProvider.errorMessage != null) {
        print(
          '❌ SplashScreen: 에러 발생 → 홈으로 이동: ${appStateProvider.errorMessage}',
        );
        _navigateToHome();
        return;
      }

      // 인증이 필요하면 본인인증 화면으로
      final needsAuth = appStateProvider.needsVerification;
      print('🔐 SplashScreen: needsVerification = $needsAuth');
      print('  - _isFirstLaunch: ${appStateProvider.isFirstLaunch}');
      print('  - _isVerified: ${appStateProvider.isVerified}');

      if (needsAuth) {
        print('📋 SplashScreen: 본인인증 화면으로 이동');
        _navigateToVerification();
      } else {
        print('🏠 SplashScreen: 홈 화면으로 이동');
        _navigateToHome();
      }
    } catch (e) {
      // 오류 시 홈 화면으로 기본 이동
      print('Navigation error: $e');
      _navigateToHome();
    }
  }

  void _navigateToVerification() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => IdentityVerificationScreen(
          onVerificationComplete: () async {
            // Provider에서 인증 완료 처리
            final appStateProvider = Provider.of<AppStateProvider>(
              context,
              listen: false,
            );
            await appStateProvider.markVerificationComplete();

            await Future.delayed(const Duration(milliseconds: 100));

            // Global Navigator 사용
            Navigator.of(context, rootNavigator: true).pushReplacement(
              MaterialPageRoute(builder: (_) => const HomeScreen()),
            );
          },
        ),
      ),
    );
  }

  void _navigateToHome() {
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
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
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          // 새로운 스플래시 이미지를 전체 화면 배경으로 설정
          image: DecorationImage(
            image: AssetImage('assets/images/new_splash_image.png'),
            fit: BoxFit.cover, // 화면에 꽉차게 표시
            filterQuality: FilterQuality.high,
            isAntiAlias: true,
          ),
        ),
        child: Stack(
          children: [
            // 텍스트는 하단에 배치
            Positioned(
              bottom: 150,
              left: 0,
              right: 0,
              child: Center(
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 20,
                    ),
                    decoration: BoxDecoration(
                      // 고양이 이미지와 어울리는 따뜻한 효과
                      color: const Color(
                        0xFFFFFFFF,
                      ).withValues(alpha: 0.9), // 반투명 흰색
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(
                          0xFF8D6E63,
                        ).withValues(alpha: 0.5), // 브라운 경계
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF000000).withValues(alpha: 0.3),
                          blurRadius: 15,
                          spreadRadius: 2,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Text(
                      '출근하자',
                      style: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E2E2E), // 진한 회색 텍스트
                        letterSpacing: 4,
                        shadows: [
                          Shadow(
                            offset: Offset(0, 2),
                            blurRadius: 4,
                            color: Color(0xFFFFFFFF), // 흰색 그림자로 가독성 향상
                          ),
                          Shadow(
                            offset: Offset(1, 1),
                            blurRadius: 2,
                            color: Color(0xFFBCAAA4), // 연한 브라운 그림자
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
