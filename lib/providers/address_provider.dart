import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../services/address_service.dart';
import 'dart:developer' as developer;

class AddressProvider extends ChangeNotifier {
  String _currentAddress = '주소 정보 없음';
  bool _isLoadingAddress = false;

  String get currentAddress => _currentAddress;
  bool get isLoadingAddress => _isLoadingAddress;

  // home_screen.dart에서 호출하는 메서드 (updateAddress)
  Future<void> updateAddress(Position position) async {
    try {
      // 효율적인 조건 체크 후 주소 요청
      final address = await AddressService.requestAddressIfNeeded(position);

      if (address != null) {
        _currentAddress = address;
        notifyListeners();
        developer.log('주소 업데이트 완료: $address');
      }
    } catch (e) {
      developer.log('주소 업데이트 오류: $e');
      // 오류 발생 시 기본 메시지 유지
    }
  }

  // 강제 주소 업데이트 (테스트용)
  Future<void> forceUpdateAddress(Position position) async {
    _isLoadingAddress = true;
    notifyListeners();

    try {
      AddressService.resetRequestState(); // 조건 리셋
      final address = await AddressService.getAddressFromCoordinates(
        position.latitude,
        position.longitude,
      );

      _currentAddress = address;
    } catch (e) {
      _currentAddress = '주소 오류 발생';
      developer.log('강제 주소 업데이트 오류: $e');
    } finally {
      _isLoadingAddress = false;
      notifyListeners();
    }
  }

  // 좌표 정보를 포함한 전체 위치 정보 반환
  String getLocationInfo(Position? position) {
    if (position == null) return '위치 정보 없음';

    final lat = position.latitude.toStringAsFixed(6);
    final lng = position.longitude.toStringAsFixed(6);

    if (_currentAddress == '주소 정보 없음') {
      return '좌표: $lat, $lng';
    } else {
      return '$_currentAddress\n($lat, $lng)';
    }
  }

  // 주소 상태 초기화
  void resetAddress() {
    _currentAddress = '주소 정보 없음';
    _isLoadingAddress = false;
    AddressService.resetRequestState();
    notifyListeners();
  }
}
