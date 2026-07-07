import 'dart:ui';

class Workplace {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final String address;
  final Color pinColor;
  final bool isDefault;
  final DateTime createdAt;

  const Workplace({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.pinColor,
    this.isDefault = false,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'pinColor': pinColor.toARGB32(),
      'isDefault': isDefault,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Workplace.fromJson(Map<String, dynamic> json) {
    return Workplace(
      id: json['id'],
      name: json['name'],
      latitude: json['latitude'],
      longitude: json['longitude'],
      address: json['address'],
      pinColor: Color(json['pinColor']),
      isDefault: json['isDefault'] ?? false,
      createdAt: DateTime.parse(json['createdAt']),
    );
  }

  Workplace copyWith({
    String? id,
    String? name,
    double? latitude,
    double? longitude,
    String? address,
    Color? pinColor,
    bool? isDefault,
    DateTime? createdAt,
  }) {
    return Workplace(
      id: id ?? this.id,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      pinColor: pinColor ?? this.pinColor,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // 미리 정의된 핀 색상들
  static const List<Color> predefinedColors = [
    Color(0xFFF44336), // 빨강
    Color(0xFF2196F3), // 파랑
    Color(0xFF4CAF50), // 초록
    Color(0xFFFF9800), // 주황
    Color(0xFF9C27B0), // 보라
    Color(0xFF00BCD4), // 청록
    Color(0xFFFFEB3B), // 노랑
    Color(0xFF795548), // 갈색
    Color(0xFF607D8B), // 청회색
    Color(0xFFE91E63), // 분홍
  ];
}
