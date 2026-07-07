class FormatUtils {
  /// 거리를 사용자 친화적인 형태로 포맷팅
  /// 1000m 미만은 m로, 1000m 이상은 km로 표시
  static String formatDistance(double distanceInMeters) {
    if (distanceInMeters < 1000) {
      return '${distanceInMeters.toStringAsFixed(0)}m';
    } else {
      double distanceInKm = distanceInMeters / 1000;
      return '${distanceInKm.toStringAsFixed(1)}km';
    }
  }

  /// 정확도를 표시하는 포맷팅
  static String formatAccuracy(double accuracyInMeters) {
    return '정확도 ±${accuracyInMeters.toStringAsFixed(0)}m';
  }

  /// 위도/경도를 간단하게 표시
  static String formatCoordinate(double coordinate) {
    return coordinate.toStringAsFixed(6);
  }
}
