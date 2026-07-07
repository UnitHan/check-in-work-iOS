import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/secure_storage_service.dart';

class ApiKeyManagementScreen extends StatefulWidget {
  const ApiKeyManagementScreen({super.key});

  @override
  State<ApiKeyManagementScreen> createState() => _ApiKeyManagementScreenState();
}

class _ApiKeyManagementScreenState extends State<ApiKeyManagementScreen> {
  final _naverMapKeyController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _hasNaverMapKey = false;

  @override
  void initState() {
    super.initState();
    _loadExistingKeys();
  }

  Future<void> _loadExistingKeys() async {
    setState(() => _isLoading = true);

    try {
      final hasKey = await SecureStorageService.hasNaverMapKey();
      setState(() {
        _hasNaverMapKey = hasKey;
      });
    } catch (e) {
      _showError('키 정보를 불러오는데 실패했습니다: $e');
    }

    setState(() => _isLoading = false);
  }

  Future<void> _saveNaverMapKey() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await SecureStorageService.saveNaverMapKey(
        _naverMapKeyController.text.trim(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('네이버 지도 API 키가 안전하게 저장되었습니다'),
            backgroundColor: Colors.green,
          ),
        );
        _naverMapKeyController.clear();
        await _loadExistingKeys();
      }
    } catch (e) {
      _showError('키 저장에 실패했습니다: $e');
    }

    setState(() => _isLoading = false);
  }

  Future<void> _deleteNaverMapKey() async {
    final confirmed = await _showDeleteConfirmation();
    if (!confirmed) return;

    setState(() => _isLoading = true);

    try {
      await SecureStorageService.deleteNaverMapKey();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('네이버 지도 API 키가 삭제되었습니다'),
            backgroundColor: Colors.orange,
          ),
        );
        await _loadExistingKeys();
      }
    } catch (e) {
      _showError('키 삭제에 실패했습니다: $e');
    }

    setState(() => _isLoading = false);
  }

  Future<bool> _showDeleteConfirmation() async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('키 삭제 확인'),
            content: const Text(
              '정말로 네이버 지도 API 키를 삭제하시겠습니까?\n\n삭제 후에는 지도 기능이 작동하지 않을 수 있습니다.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('취소'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('삭제'),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }
  }

  @override
  void dispose() {
    _naverMapKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('설정 키 관리'),
        backgroundColor: const Color(0xFF4285F4),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 보안 안내
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.blue.withValues(alpha: 0.3),
                        ),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.security, color: Colors.blue),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'API 키는 SHA-256 암호화되어 안전하게 저장됩니다.\n앱 전용 저장소에 보관되어 외부 접근이 차단됩니다.',
                              style: TextStyle(fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // 네이버 지도 API 키 섹션
                    const Text(
                      '네이버 지도 API 키',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // 현재 상태 표시
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _hasNaverMapKey
                            ? Colors.green.withValues(alpha: 0.1)
                            : Colors.grey.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _hasNaverMapKey
                                ? Icons.check_circle
                                : Icons.warning,
                            color: _hasNaverMapKey
                                ? Colors.green
                                : Colors.orange,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _hasNaverMapKey
                                ? '네이버 지도 API 키가 등록되어 있습니다'
                                : 'API 키가 등록되지 않았습니다',
                            style: TextStyle(
                              color: _hasNaverMapKey
                                  ? Colors.green
                                  : Colors.orange,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // API 키 입력 필드
                    TextFormField(
                      controller: _naverMapKeyController,
                      decoration: const InputDecoration(
                        labelText: '네이버 지도 Client ID',
                        hintText: 'Client ID를 입력하세요',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.map),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Client ID를 입력해주세요';
                        }
                        if (value.trim().length < 10) {
                          return 'Client ID가 너무 짧습니다';
                        }
                        return null;
                      },
                      obscureText: true,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[a-zA-Z0-9_-]'),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // 버튼들
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _saveNaverMapKey,
                            icon: const Icon(Icons.save),
                            label: const Text('저장'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF4285F4),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        if (_hasNaverMapKey) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _deleteNaverMapKey,
                              icon: const Icon(Icons.delete),
                              label: const Text('삭제'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),

                    const SizedBox(height: 24),

                    // 도움말
                    const Text(
                      '도움말',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '• 네이버 클라우드 플랫폼에서 Maps 서비스를 신청하세요\n'
                      '• Application에서 Client ID를 확인하여 입력하세요\n'
                      '• API 키는 암호화되어 안전하게 보관됩니다\n'
                      '• 키를 변경하려면 새로운 키를 입력 후 저장하세요',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
