import 'pose_keypoint.dart';

class PoseResult {
  final List<PoseKeypoint> keypoints;
  final double confidence;
  final DateTime timestamp;
  
  const PoseResult({
    required this.keypoints,
    required this.confidence,
    required this.timestamp,
  });
  
  Map<String, dynamic> toJson() {
    return {
      'keypoints': keypoints.map((kp) => kp.toJson()).toList(),
      'confidence': confidence,
      'timestamp': timestamp.toIso8601String(),
    };
  }
  
  factory PoseResult.fromJson(Map<String, dynamic> json) {
    return PoseResult(
      keypoints: (json['keypoints'] as List)
          .map((kp) => PoseKeypoint.fromJson(kp as Map<String, dynamic>))
          .toList(),
      confidence: (json['confidence'] as num).toDouble(),
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
  
  // Helper methods for common pose analysis
  PoseKeypoint? getKeypointByName(String name) {
    try {
      return keypoints.firstWhere((kp) => kp.name == name);
    } catch (e) {
      return null;
    }
  }
  
  double getDistanceBetweenKeypoints(String name1, String name2) {
    final kp1 = getKeypointByName(name1);
    final kp2 = getKeypointByName(name2);
    
    if (kp1 == null || kp2 == null) return 0.0;
    
    final dx = kp1.x - kp2.x;
    final dy = kp1.y - kp2.y;
    return (dx * dx + dy * dy).sqrt();
  }
  
  double getAngleBetweenKeypoints(String center, String point1, String point2) {
    final centerKp = getKeypointByName(center);
    final kp1 = getKeypointByName(point1);
    final kp2 = getKeypointByName(point2);
    
    if (centerKp == null || kp1 == null || kp2 == null) return 0.0;
    
    // Calculate vectors
    final v1x = kp1.x - centerKp.x;
    final v1y = kp1.y - centerKp.y;
    final v2x = kp2.x - centerKp.x;
    final v2y = kp2.y - centerKp.y;
    
    // Calculate angle using dot product
    final dot = v1x * v2x + v1y * v2y;
    final mag1 = (v1x * v1x + v1y * v1y).sqrt();
    final mag2 = (v2x * v2x + v2y * v2y).sqrt();
    
    if (mag1 == 0.0 || mag2 == 0.0) return 0.0;
    
    final cosAngle = dot / (mag1 * mag2);
    final angle = cosAngle.acos() * 180.0 / 3.14159265359;
    
    return angle;
  }
  
  @override
  String toString() {
    return 'PoseResult(keypoints: ${keypoints.length}, confidence: $confidence, timestamp: $timestamp)';
  }
  
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    
    return other is PoseResult &&
        other.keypoints.length == keypoints.length &&
        other.confidence == confidence &&
        other.timestamp == timestamp;
  }
  
  @override
  int get hashCode {
    return keypoints.hashCode ^
        confidence.hashCode ^
        timestamp.hashCode;
  }
}