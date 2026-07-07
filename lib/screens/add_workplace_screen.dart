import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/workplace_provider.dart';
import '../models/workplace_model.dart';

class AddWorkplaceScreen extends StatefulWidget {
  const AddWorkplaceScreen({super.key});

  @override
  State<AddWorkplaceScreen> createState() => _AddWorkplaceScreenState();
}

class _AddWorkplaceScreenState extends State<AddWorkplaceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();

  Color _selectedColor = const Color(0xFF2196F3);
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // 사용 가능한 색상 중 첫 번째를 기본값으로 설정
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<WorkplaceProvider>(context, listen: false);
      _selectedColor = provider.getNextAvailableColor();
      setState(() {});
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('출근지 추가'),
        backgroundColor: const Color(0xFF4285F4),
        foregroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveWorkplace,
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text(
                    '저장',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 출근지 이름
            _buildInputCard(
              title: '출근지 이름',
              child: TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  hintText: '예: 본사, 지사, 고객사 등',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return '출근지 이름을 입력해주세요.';
                  }
                  if (value.trim().length > 30) {
                    return '출근지 이름은 30자 이내로 입력해주세요.';
                  }
                  return null;
                },
              ),
            ),

            const SizedBox(height: 16),

            // 주소
            _buildInputCard(
              title: '주소',
              child: TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(
                  hintText: '예: 서울특별시 강남구 테헤란로 123',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return '주소를 입력해주세요.';
                  }
                  return null;
                },
              ),
            ),

            const SizedBox(height: 16),

            // 좌표 정보
            _buildInputCard(
              title: '좌표 정보',
              child: Column(
                children: [
                  TextFormField(
                    controller: _latitudeController,
                    decoration: const InputDecoration(
                      labelText: '위도 (Latitude)',
                      hintText: '예: 37.566826',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: _validateLatitude,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _longitudeController,
                    decoration: const InputDecoration(
                      labelText: '경도 (Longitude)',
                      hintText: '예: 126.978656',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: _validateLongitude,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 핀 색상 선택
            _buildInputCard(
              title: '핀 색상',
              child: Consumer<WorkplaceProvider>(
                builder: (context, provider, child) {
                  final availableColors = provider.getAvailableColors();

                  if (availableColors.isEmpty) {
                    return const Text(
                      '사용 가능한 색상이 없습니다. (최대 10개 출근지)',
                      style: TextStyle(color: Colors.red),
                    );
                  }

                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: availableColors.map((color) {
                      final isSelected = _selectedColor == color;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedColor = color;
                          });
                        },
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected
                                  ? Colors.black
                                  : Colors.grey[300]!,
                              width: isSelected ? 3 : 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.location_on,
                            color: Colors.white,
                            size: isSelected ? 28 : 24,
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            // 도움말
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue[700]),
                      const SizedBox(width: 8),
                      Text(
                        '좌표 찾는 방법',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue[700],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '1. 구글 지도에서 원하는 위치를 우클릭\n'
                    '2. 첫 번째 숫자가 위도, 두 번째 숫자가 경도\n'
                    '3. 클릭하면 자동으로 복사됩니다\n'
                    '4. 소수점 6자리까지 입력하면 정확합니다',
                    style: TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputCard({required String title, required Widget child}) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }

  String? _validateLatitude(String? value) {
    if (value == null || value.trim().isEmpty) {
      return '위도를 입력해주세요.';
    }

    final latitude = double.tryParse(value.trim());
    if (latitude == null) {
      return '올바른 숫자를 입력해주세요.';
    }

    if (latitude < -90 || latitude > 90) {
      return '위도는 -90 ~ 90 사이의 값이어야 합니다.';
    }

    return null;
  }

  String? _validateLongitude(String? value) {
    if (value == null || value.trim().isEmpty) {
      return '경도를 입력해주세요.';
    }

    final longitude = double.tryParse(value.trim());
    if (longitude == null) {
      return '올바른 숫자를 입력해주세요.';
    }

    if (longitude < -180 || longitude > 180) {
      return '경도는 -180 ~ 180 사이의 값이어야 합니다.';
    }

    return null;
  }

  Future<void> _saveWorkplace() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final provider = Provider.of<WorkplaceProvider>(context, listen: false);

      final workplace = Workplace(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: _nameController.text.trim(),
        latitude: double.parse(_latitudeController.text.trim()),
        longitude: double.parse(_longitudeController.text.trim()),
        address: _addressController.text.trim(),
        pinColor: _selectedColor,
        isDefault: false,
        createdAt: DateTime.now(),
      );

      final success = await provider.addWorkplace(workplace);

      if (success) {
        if (mounted) {
          Navigator.pop(context, true);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('출근지 추가에 실패했습니다. (최대 10개까지 등록 가능)'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('오류가 발생했습니다: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
