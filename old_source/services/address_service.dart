import "dart:convert";
import "dart:developer" as developer;
import "package:http/http.dart" as http;
import "package:geolocator/geolocator.dart";

class AddressService {
  static const String _clientId = "1ovwfwv1ir";
  static const String _clientSecret =
      "AMmsnBakuTalh9P734BOVMHZ1dQHHarFIvOqwCn0"; // 환경변수로 이동 권장
  static const String _baseUrl =
      "https://maps.apigw.ntruss.com/map-reversegeocode/v2/gc";

  static DateTime? _lastRequestTime;
  static Position? _lastPosition;
  static const double _minDistanceThreshold = 100.0; // 100미터
  static const int _minTimeInterval = 30; // 30초

  /// 주소 요청이 필요한지 확인
  static bool shouldRequestAddress(Position position) {
    final now = DateTime.now();

    // GPS 정확도가 너무 낮으면 스킵
    if (position.accuracy > 50.0) {
      developer.log(
        "GPS accuracy too low: ${position.accuracy}m",
        name: 'AddressService',
      );
      return false;
    }

    // 첫 번째 요청
    if (_lastRequestTime == null || _lastPosition == null) {
      return true;
    }

    // 시간 간격 체크 (30초 이내면 스킵)
    final timeDiff = now.difference(_lastRequestTime!).inSeconds;
    if (timeDiff < _minTimeInterval) {
      developer.log(
        "Time interval too short: ${timeDiff}s",
        name: 'AddressService',
      );
      return false;
    }

    // 거리 체크 (100m 이내면 스킵)
    final distance = Geolocator.distanceBetween(
      _lastPosition!.latitude,
      _lastPosition!.longitude,
      position.latitude,
      position.longitude,
    );

    if (distance < _minDistanceThreshold) {
      developer.log(
        "Distance too short: ${distance.toStringAsFixed(1)}m",
        name: 'AddressService',
      );
      return false;
    }

    return true;
  }

  /// 좌표를 주소로 변환
  static Future<String> getAddressFromCoordinates(
    double lat,
    double lng,
  ) async {
    try {
      final String coords = "$lng,$lat"; // 경도,위도 순서

      final Uri uri = Uri.parse(_baseUrl).replace(
        queryParameters: {
          "coords": coords,
          "output": "json",
          "orders": "roadaddr,addr",
        },
      );

      final response = await http.get(
        uri,
        headers: {
          "x-ncp-apigw-api-key-id": _clientId,
          "x-ncp-apigw-api-key": _clientSecret,
        },
      );

      developer.log(
        "Address API Response: ${response.statusCode}, Body Length: ${response.body.length}",
        name: 'AddressService',
      );

      if (response.statusCode == 200 && response.body.isNotEmpty) {
        final data = json.decode(response.body);

        // status 체크
        final status = data["status"];
        if (status != null && status["code"] != 0) {
          developer.log(
            "API Error: ${status["message"]}",
            name: 'AddressService',
          );
          return "주소를 찾을 수 없습니다";
        }

        final results = data["results"] as List<dynamic>?;

        if (results != null && results.isNotEmpty) {
          // 도로명 주소 우선 검색
          for (final result in results) {
            if (result["name"] == "roadaddr") {
              final region = result["region"] as Map<String, dynamic>?;
              final land = result["land"] as Map<String, dynamic>?;

              if (region != null && land != null) {
                final parts = <String>[];

                final area1 = region["area1"] as Map<String, dynamic>?;
                final area2 = region["area2"] as Map<String, dynamic>?;
                final area3 = region["area3"] as Map<String, dynamic>?;

                if (area1?["name"] != null &&
                    area1!["name"].toString().isNotEmpty) {
                  parts.add(area1["name"]);
                }
                if (area2?["name"] != null &&
                    area2!["name"].toString().isNotEmpty) {
                  parts.add(area2["name"]);
                }
                if (area3?["name"] != null &&
                    area3!["name"].toString().isNotEmpty) {
                  parts.add(area3["name"]);
                }
                if (land["name"] != null &&
                    land["name"].toString().isNotEmpty) {
                  parts.add(land["name"]);
                }
                if (land["number1"] != null &&
                    land["number1"].toString().isNotEmpty) {
                  parts.add(land["number1"]);
                }

                if (parts.isNotEmpty) {
                  return parts.join(" ");
                }
              }
            }
          }

          // 지번 주소 검색
          for (final result in results) {
            if (result["name"] == "addr") {
              final region = result["region"] as Map<String, dynamic>?;
              final land = result["land"] as Map<String, dynamic>?;

              if (region != null) {
                final parts = <String>[];

                final area1 = region["area1"] as Map<String, dynamic>?;
                final area2 = region["area2"] as Map<String, dynamic>?;
                final area3 = region["area3"] as Map<String, dynamic>?;
                final area4 = region["area4"] as Map<String, dynamic>?;

                if (area1?["name"] != null &&
                    area1!["name"].toString().isNotEmpty) {
                  parts.add(area1["name"]);
                }
                if (area2?["name"] != null &&
                    area2!["name"].toString().isNotEmpty) {
                  parts.add(area2["name"]);
                }
                if (area3?["name"] != null &&
                    area3!["name"].toString().isNotEmpty) {
                  parts.add(area3["name"]);
                }
                if (area4?["name"] != null &&
                    area4!["name"].toString().isNotEmpty) {
                  parts.add(area4["name"]);
                }

                if (land != null) {
                  if (land["number1"] != null &&
                      land["number1"].toString().isNotEmpty) {
                    String address = land["number1"].toString();
                    if (land["number2"] != null &&
                        land["number2"].toString().isNotEmpty) {
                      address += "-${land["number2"]}";
                    }
                    parts.add(address);
                  }
                }

                if (parts.isNotEmpty) {
                  return parts.join(" ");
                }
              }
            }
          }
        }
      }

      return "주소 정보를 찾을 수 없습니다";
    } catch (e) {
      developer.log("Address Service Error: $e", name: 'AddressService');
      return "위치 정보를 가져올 수 없습니다";
    }
  }

  /// 주소 요청 상태 업데이트
  static void updateRequestState(Position position) {
    _lastRequestTime = DateTime.now();
    _lastPosition = position;
  }

  /// 조건을 확인하고 필요한 경우에만 주소 요청
  static Future<String?> requestAddressIfNeeded(Position position) async {
    if (!shouldRequestAddress(position)) {
      return null; // 조건을 만족하지 않으면 null 반환
    }

    final address = await getAddressFromCoordinates(
      position.latitude,
      position.longitude,
    );

    // 요청 상태 업데이트
    updateRequestState(position);

    return address;
  }

  /// 요청 상태 초기화
  static void resetRequestState() {
    _lastRequestTime = null;
    _lastPosition = null;
  }
}
