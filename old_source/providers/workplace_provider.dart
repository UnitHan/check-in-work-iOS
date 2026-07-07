import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/workplace_model.dart';

class WorkplaceProvider extends ChangeNotifier {
  List<Workplace> _workplaces = [];
  Workplace? _defaultWorkplace;
  static const int maxWorkplaces = 10;

  List<Workplace> get workplaces => _workplaces;
  Workplace? get defaultWorkplace => _defaultWorkplace;

  // 기본 마곡사옥 데이터
  static final Workplace _defaultMagokOffice = Workplace(
    id: 'default_magok',
    name: 'LG유플러스 마곡사옥',
    latitude: 37.561912034452845,
    longitude: 126.8344745663847,
    address: '서울특별시 강서구 마곡중앙8로 71',
    pinColor: const Color(0xFF2196F3),
    isDefault: true,
    createdAt: DateTime.now(),
  );

  WorkplaceProvider() {
    _loadWorkplaces();
  }

  Future<void> _loadWorkplaces() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final workplacesJson = prefs.getString('workplaces');

      if (workplacesJson != null) {
        final List<dynamic> workplacesData = json.decode(workplacesJson);
        _workplaces = workplacesData
            .map((data) => Workplace.fromJson(data))
            .toList();

        // 기본 출근지 찾기
        _defaultWorkplace = _workplaces.firstWhere(
          (w) => w.isDefault,
          orElse: () => _defaultMagokOffice,
        );
      } else {
        // 첫 실행 시 마곡사옥을 기본으로 설정
        _workplaces = [_defaultMagokOffice];
        _defaultWorkplace = _defaultMagokOffice;
        await _saveWorkplaces();
      }

      notifyListeners();
      print('📍 출근지 데이터 로드 완료: ${_workplaces.length}개');
    } catch (e) {
      print('❌ 출근지 데이터 로드 실패: $e');
      // 오류 시 기본값 설정
      _workplaces = [_defaultMagokOffice];
      _defaultWorkplace = _defaultMagokOffice;
      notifyListeners();
    }
  }

  Future<void> _saveWorkplaces() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final workplacesJson = json.encode(
        _workplaces.map((w) => w.toJson()).toList(),
      );
      await prefs.setString('workplaces', workplacesJson);
      print('💾 출근지 데이터 저장 완료');
    } catch (e) {
      print('❌ 출근지 데이터 저장 실패: $e');
    }
  }

  Future<bool> addWorkplace(Workplace workplace) async {
    if (_workplaces.length >= maxWorkplaces) {
      return false; // 최대 개수 초과
    }

    // ID 중복 체크
    if (_workplaces.any((w) => w.id == workplace.id)) {
      return false;
    }

    _workplaces.add(workplace);
    await _saveWorkplaces();
    notifyListeners();
    return true;
  }

  Future<void> removeWorkplace(String id) async {
    // 기본 마곡사옥은 삭제 불가
    if (id == 'default_magok') {
      return;
    }

    final workplace = _workplaces.firstWhere((w) => w.id == id);
    _workplaces.removeWhere((w) => w.id == id);

    // 삭제된 출근지가 기본이었다면 마곡사옥을 기본으로 설정
    if (workplace.isDefault) {
      await setDefaultWorkplace('default_magok');
    }

    await _saveWorkplaces();
    notifyListeners();
  }

  Future<void> setDefaultWorkplace(String id) async {
    // 모든 출근지의 기본값을 false로 설정
    _workplaces = _workplaces.map((w) => w.copyWith(isDefault: false)).toList();

    // 선택된 출근지를 기본으로 설정
    final index = _workplaces.indexWhere((w) => w.id == id);
    if (index != -1) {
      _workplaces[index] = _workplaces[index].copyWith(isDefault: true);
      _defaultWorkplace = _workplaces[index];
    }

    await _saveWorkplaces();
    notifyListeners();
    print('🎯 기본 출근지 변경: ${_defaultWorkplace?.name}');
  }

  Future<void> updateWorkplace(Workplace updatedWorkplace) async {
    final index = _workplaces.indexWhere((w) => w.id == updatedWorkplace.id);
    if (index != -1) {
      _workplaces[index] = updatedWorkplace;

      if (updatedWorkplace.isDefault) {
        _defaultWorkplace = updatedWorkplace;
      }

      await _saveWorkplaces();
      notifyListeners();
    }
  }

  // 사용 가능한 핀 색상 가져오기 (이미 사용중인 색상 제외)
  List<Color> getAvailableColors() {
    final usedColors = _workplaces.map((w) => w.pinColor).toSet();
    return Workplace.predefinedColors
        .where((color) => !usedColors.contains(color))
        .toList();
  }

  // 다음 사용 가능한 색상 가져오기
  Color getNextAvailableColor() {
    final availableColors = getAvailableColors();
    if (availableColors.isNotEmpty) {
      return availableColors.first;
    }
    // 모든 색상이 사용중이면 랜덤하게 반환
    return Workplace.predefinedColors[_workplaces.length %
        Workplace.predefinedColors.length];
  }
}
