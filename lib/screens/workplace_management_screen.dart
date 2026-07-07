import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/workplace_provider.dart';
import '../models/workplace_model.dart';
import 'add_workplace_screen.dart';

class WorkplaceManagementScreen extends StatelessWidget {
  const WorkplaceManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('출근지 관리'),
        backgroundColor: const Color(0xFF4285F4),
        foregroundColor: Colors.white,
        actions: [
          Consumer<WorkplaceProvider>(
            builder: (context, provider, child) {
              final canAdd =
                  provider.workplaces.length < WorkplaceProvider.maxWorkplaces;
              return IconButton(
                onPressed: canAdd
                    ? () async {
                        final result = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AddWorkplaceScreen(),
                          ),
                        );
                        if (result == true && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('출근지가 추가되었습니다.')),
                          );
                        }
                      }
                    : null,
                icon: const Icon(Icons.add),
                tooltip: canAdd
                    ? '출근지 추가'
                    : '최대 ${WorkplaceProvider.maxWorkplaces}개까지 등록 가능',
              );
            },
          ),
        ],
      ),
      body: Consumer<WorkplaceProvider>(
        builder: (context, provider, child) {
          if (provider.workplaces.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.location_off, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    '등록된 출근지가 없습니다.',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: provider.workplaces.length,
            itemBuilder: (context, index) {
              final workplace = provider.workplaces[index];
              return _WorkplaceCard(
                workplace: workplace,
                onSetDefault: () async {
                  await provider.setDefaultWorkplace(workplace.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${workplace.name}이(가) 기본 출근지로 설정되었습니다.'),
                      ),
                    );
                  }
                },
                onDelete: workplace.id == 'default_magok'
                    ? null // 기본 마곡사옥은 삭제 불가
                    : () async {
                        final confirmed = await _showDeleteConfirmDialog(
                          context,
                          workplace.name,
                        );
                        if (confirmed && context.mounted) {
                          await provider.removeWorkplace(workplace.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${workplace.name}이(가) 삭제되었습니다.'),
                            ),
                          );
                        }
                      },
              );
            },
          );
        },
      ),
    );
  }

  Future<bool> _showDeleteConfirmDialog(
    BuildContext context,
    String workplaceName,
  ) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('출근지 삭제'),
            content: Text('$workplaceName을(를) 삭제하시겠습니까?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('취소'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('삭제'),
              ),
            ],
          ),
        ) ??
        false;
  }
}

class _WorkplaceCard extends StatelessWidget {
  final Workplace workplace;
  final VoidCallback onSetDefault;
  final VoidCallback? onDelete;

  const _WorkplaceCard({
    required this.workplace,
    required this.onSetDefault,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          // 상세 정보 다이얼로그 표시
          _showWorkplaceDetails(context);
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // 핀 색상 표시
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: workplace.pinColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.location_on,
                  size: 16,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 16),
              // 출근지 정보
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            workplace.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (workplace.isDefault)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              '기본',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      workplace.address,
                      style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '위도: ${workplace.latitude.toStringAsFixed(6)}, 경도: ${workplace.longitude.toStringAsFixed(6)}',
                      style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                    ),
                  ],
                ),
              ),
              // 액션 버튼들
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!workplace.isDefault)
                    IconButton(
                      onPressed: onSetDefault,
                      icon: const Icon(Icons.star_border),
                      tooltip: '기본 출근지로 설정',
                      color: Colors.grey[600],
                    ),
                  if (onDelete != null)
                    IconButton(
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline),
                      tooltip: '삭제',
                      color: Colors.red[400],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showWorkplaceDetails(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(workplace.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DetailRow(label: '주소', value: workplace.address),
            _DetailRow(
              label: '위도',
              value: workplace.latitude.toStringAsFixed(8),
            ),
            _DetailRow(
              label: '경도',
              value: workplace.longitude.toStringAsFixed(8),
            ),
            _DetailRow(label: '등록일', value: _formatDate(workplace.createdAt)),
            Row(
              children: [
                const Text(
                  '핀 색상: ',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: workplace.pinColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}.${date.month.toString().padLeft(2, '0')}.${date.day.toString().padLeft(2, '0')}';
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 60,
            child: Text(
              '$label: ',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
