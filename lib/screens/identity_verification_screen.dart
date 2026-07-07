import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/identity_verification_service.dart';

/// 본인인증 화면 - 최초 실행 시 한 번만 표시
/// 완전 보안 기반 인증 시스템
class IdentityVerificationScreen extends StatefulWidget {
  final VoidCallback? onVerificationComplete;

  const IdentityVerificationScreen({super.key, this.onVerificationComplete});

  @override
  State<IdentityVerificationScreen> createState() =>
      _IdentityVerificationScreenState();
}

class _IdentityVerificationScreenState extends State<IdentityVerificationScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _joinDateController = TextEditingController();
  final _focusNode = FocusNode();

  late AnimationController _animationController;
  late AnimationController _pulseController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _slideAnimation;
  late Animation<double> _pulseAnimation;

  bool _isVerifying = false;
  String? _errorMessage;

  late IdentityVerificationService _verificationService;

  @override
  void initState() {
    super.initState();
    _verificationService = IdentityVerificationService();
    _setupAnimations();

    // 자동 포커스 (키보드 자동 표시)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _slideAnimation = Tween<double>(begin: 50.0, end: 0.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.elasticOut),
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _animationController.forward();
    _pulseController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _joinDateController.dispose();
    _focusNode.dispose();
    _animationController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _performVerification() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    try {
      // 햅틱 피드백
      HapticFeedback.lightImpact();

      print('🔍 UI: 인증 시작');

      final result = await _verificationService.verifyIdentity(
        _joinDateController.text.trim(),
      );

      print(
        '🔍 UI: 인증 결과 - success: ${result.success}, message: ${result.message}',
      );

      if (mounted) {
        if (result.success) {
          print('✅ UI: 인증 성공 처리');
          HapticFeedback.heavyImpact();

          // 성공 애니메이션
          await _showSuccessAnimation();

          if (widget.onVerificationComplete != null) {
            print('📞 UI: onVerificationComplete 콜백 호출');
            // mounted 체크 후 콜백 호출 (old_source 방식)
            if (mounted) {
              widget.onVerificationComplete!();
            }
          }
        } else {
          print('❌ UI: 인증 실패 처리');
          HapticFeedback.vibrate();
          setState(() {
            _errorMessage = result.message;
          });

          // 에러 애니메이션 (흔들기)
          _shakeAnimation();
        }
      }
    } catch (e, stackTrace) {
      print('💥 UI: 예외 발생 - $e');
      print('📍 UI: 스택 트레이스 - $stackTrace');
      if (mounted) {
        HapticFeedback.vibrate();
        setState(() {
          _errorMessage = '시스템 오류가 발생했습니다. 잠시 후 다시 시도해주세요.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isVerifying = false;
        });
      }
    }
  }

  Future<void> _showSuccessAnimation() async {
    // 성공 애니메이션 로직
    await Future.delayed(const Duration(milliseconds: 500));
  }

  void _shakeAnimation() {
    _animationController.reset();
    _animationController.forward();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEAD9C4), // Sand Beige 배경색
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _fadeAnimation,
          builder: (context, child) {
            return Opacity(
              opacity: _fadeAnimation.value,
              child: Transform.translate(
                offset: Offset(0, _slideAnimation.value),
                child: _buildContent(),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildContent() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFFEAD9C4), // Sand Beige 단색 배경
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const SizedBox(height: 80),

            // 보안 아이콘
            AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _pulseAnimation.value,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: const Color(
                        0xFF8D6E63,
                      ).withValues(alpha: 0.15), // 브라운 톤
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFF5D4037,
                          ).withValues(alpha: 0.2), // 다크 브라운 그림자
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(60),
                      child: Image.asset(
                        'assets/icons/location_overlay_cat_icon.webp',
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 40),

            // 제목
            const Text(
              '본인인증',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Color(0xFF3E2723), // 다크 브라운 텍스트
                letterSpacing: 1.2,
              ),
            ),

            const SizedBox(height: 12),

            // 부제목
            Text(
              '앱 사용을 위해 본인인증이 필요합니다',
              style: TextStyle(
                fontSize: 16,
                color: const Color(
                  0xFF5D4037,
                ).withValues(alpha: 0.8), // 미디엄 브라운 텍스트
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 60),

            // 인증 폼
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '인증번호를 입력하세요',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF3E2723), // 다크 브라운
                      ),
                    ),

                    const SizedBox(height: 8),

                    TextFormField(
                      controller: _joinDateController,
                      focusNode: _focusNode,
                      keyboardType: TextInputType.number,
                      maxLength: 8,
                      obscureText: true, // 보안을 위해 숨김 처리
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        hintText: '8자리 숫자',
                        prefixIcon: const Icon(
                          Icons.date_range,
                          color: Color(0xFF8D6E63), // 브라운 톤
                        ),
                        suffixIcon: _joinDateController.text.length == 8
                            ? const Icon(
                                Icons.check_circle,
                                color: Colors.green,
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFFE5E7EB),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF8D6E63), // 브라운 톤
                            width: 2,
                          ),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Colors.red,
                            width: 2,
                          ),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF9FAFB),
                        counterText: '', // 글자 수 카운터 숨김
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return '인증번호를 입력해주세요.';
                        }
                        if (value.length != 8) {
                          return '8자리 숫자를 입력해주세요.';
                        }
                        return null;
                      },
                      onChanged: (value) {
                        setState(() {
                          _errorMessage = null;
                        });
                      },
                    ),

                    // 에러 메시지
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red[200]!),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline,
                              color: Colors.red[600],
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: TextStyle(
                                  color: Colors.red[600],
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),

                    // 인증 버튼
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isVerifying ? null : _performVerification,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF8D6E63), // 브라운 톤
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          disabledBackgroundColor: const Color(
                            0xFFBCAAA4,
                          ), // 연한 브라운
                        ),
                        child: _isVerifying
                            ? const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 12),
                                  Text(
                                    '인증 중...',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              )
                            : const Text(
                                '본인인증',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 40), const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
