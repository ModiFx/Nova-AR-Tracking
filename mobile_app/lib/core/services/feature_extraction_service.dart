import 'dart:math' as math;
import '../models/pose_result.dart';
import '../models/pose_keypoint.dart';

class FeatureExtractionService {
  
  /// Extract per-frame features from a pose result
  Map<String, double> extractPerFrameFeatures(PoseResult pose) {
    final features = <String, double>{};
    
    // Joint angles
    features.addAll(_extractJointAngles(pose));
    
    // Normalized distances
    features.addAll(_extractNormalizedDistances(pose));
    
    // Symmetry ratios
    features.addAll(_extractSymmetryRatios(pose));
    
    // Keypoint confidences
    features.addAll(_extractKeypointConfidences(pose));
    
    // Overall pose metrics
    features.addAll(_extractOverallMetrics(pose));
    
    return features;
  }
  
  /// Extract temporal features from a sequence of poses
  Map<String, double> extractTemporalFeatures(List<PoseResult> poses) {
    if (poses.isEmpty) return {};
    
    final features = <String, double>{};
    
    // Extract per-frame features for each pose
    final allPerFrameFeatures = poses.map((pose) => extractPerFrameFeatures(pose)).toList();
    
    // Calculate temporal statistics
    for (final featureName in allPerFrameFeatures.first.keys) {
      final values = allPerFrameFeatures.map((f) => f[featureName] ?? 0.0).toList();
      
      features['${featureName}_min'] = values.reduce(math.min);
      features['${featureName}_max'] = values.reduce(math.max);
      features['${featureName}_mean'] = values.reduce((a, b) => a + b) / values.length;
      features['${featureName}_std'] = _calculateStandardDeviation(values);
      features['${featureName}_range'] = features['${featureName}_max']! - features['${featureName}_min']!;
    }
    
    // Angular velocities
    features.addAll(_extractAngularVelocities(poses));
    
    // Duration-based features
    features.addAll(_extractDurationFeatures(poses));
    
    return features;
  }
  
  Map<String, double> _extractJointAngles(PoseResult pose) {
    final angles = <String, double>{};
    
    // Hip angle (hip-knee-ankle)
    final leftHipAngle = _calculateAngle(pose, 'left_hip', 'left_knee', 'left_ankle');
    final rightHipAngle = _calculateAngle(pose, 'right_hip', 'right_knee', 'right_ankle');
    angles['left_hip_angle'] = leftHipAngle;
    angles['right_hip_angle'] = rightHipAngle;
    angles['avg_hip_angle'] = (leftHipAngle + rightHipAngle) / 2;
    
    // Knee angle (hip-knee-ankle)
    final leftKneeAngle = _calculateAngle(pose, 'left_hip', 'left_knee', 'left_ankle');
    final rightKneeAngle = _calculateAngle(pose, 'right_hip', 'right_knee', 'right_ankle');
    angles['left_knee_angle'] = leftKneeAngle;
    angles['right_knee_angle'] = rightKneeAngle;
    angles['avg_knee_angle'] = (leftKneeAngle + rightKneeAngle) / 2;
    
    // Shoulder angle (hip-shoulder-wrist)
    final leftShoulderAngle = _calculateAngle(pose, 'left_hip', 'left_shoulder', 'left_wrist');
    final rightShoulderAngle = _calculateAngle(pose, 'right_hip', 'right_shoulder', 'right_wrist');
    angles['left_shoulder_angle'] = leftShoulderAngle;
    angles['right_shoulder_angle'] = rightShoulderAngle;
    angles['avg_shoulder_angle'] = (leftShoulderAngle + rightShoulderAngle) / 2;
    
    // Elbow angle (shoulder-elbow-wrist)
    final leftElbowAngle = _calculateAngle(pose, 'left_shoulder', 'left_elbow', 'left_wrist');
    final rightElbowAngle = _calculateAngle(pose, 'right_shoulder', 'right_elbow', 'right_wrist');
    angles['left_elbow_angle'] = leftElbowAngle;
    angles['right_elbow_angle'] = rightElbowAngle;
    angles['avg_elbow_angle'] = (leftElbowAngle + rightElbowAngle) / 2;
    
    // Ankle angle (knee-ankle-toe approximation using knee position)
    final leftAnkleAngle = _calculateAngle(pose, 'left_knee', 'left_ankle', 'left_ankle');
    final rightAnkleAngle = _calculateAngle(pose, 'right_knee', 'right_ankle', 'right_ankle');
    angles['left_ankle_angle'] = leftAnkleAngle;
    angles['right_ankle_angle'] = rightAnkleAngle;
    angles['avg_ankle_angle'] = (leftAnkleAngle + rightAnkleAngle) / 2;
    
    return angles;
  }
  
  Map<String, double> _extractNormalizedDistances(PoseResult pose) {
    final distances = <String, double>{};
    
    // Shoulder width (normalized)
    final shoulderWidth = pose.getDistanceBetweenKeypoints('left_shoulder', 'right_shoulder');
    distances['shoulder_width'] = shoulderWidth;
    
    // Hip width (normalized)
    final hipWidth = pose.getDistanceBetweenKeypoints('left_hip', 'right_hip');
    distances['hip_width'] = hipWidth;
    
    // Torso height (shoulder to hip)
    final leftTorsoHeight = pose.getDistanceBetweenKeypoints('left_shoulder', 'left_hip');
    final rightTorsoHeight = pose.getDistanceBetweenKeypoints('right_shoulder', 'right_hip');
    distances['left_torso_height'] = leftTorsoHeight;
    distances['right_torso_height'] = rightTorsoHeight;
    distances['avg_torso_height'] = (leftTorsoHeight + rightTorsoHeight) / 2;
    
    // Thigh length (hip to knee)
    final leftThighLength = pose.getDistanceBetweenKeypoints('left_hip', 'left_knee');
    final rightThighLength = pose.getDistanceBetweenKeypoints('right_hip', 'right_knee');
    distances['left_thigh_length'] = leftThighLength;
    distances['right_thigh_length'] = rightThighLength;
    distances['avg_thigh_length'] = (leftThighLength + rightThighLength) / 2;
    
    // Shank length (knee to ankle)
    final leftShankLength = pose.getDistanceBetweenKeypoints('left_knee', 'left_ankle');
    final rightShankLength = pose.getDistanceBetweenKeypoints('right_knee', 'right_ankle');
    distances['left_shank_length'] = leftShankLength;
    distances['right_shank_length'] = rightShankLength;
    distances['avg_shank_length'] = (leftShankLength + rightShankLength) / 2;
    
    return distances;
  }
  
  Map<String, double> _extractSymmetryRatios(PoseResult pose) {
    final ratios = <String, double>{};
    
    // Left vs right symmetry ratios
    final leftHipAngle = _calculateAngle(pose, 'left_hip', 'left_knee', 'left_ankle');
    final rightHipAngle = _calculateAngle(pose, 'right_hip', 'right_knee', 'right_ankle');
    ratios['hip_angle_symmetry'] = _calculateSymmetryRatio(leftHipAngle, rightHipAngle);
    
    final leftKneeAngle = _calculateAngle(pose, 'left_hip', 'left_knee', 'left_ankle');
    final rightKneeAngle = _calculateAngle(pose, 'right_hip', 'right_knee', 'right_ankle');
    ratios['knee_angle_symmetry'] = _calculateSymmetryRatio(leftKneeAngle, rightKneeAngle);
    
    final leftShoulderAngle = _calculateAngle(pose, 'left_hip', 'left_shoulder', 'left_wrist');
    final rightShoulderAngle = _calculateAngle(pose, 'right_hip', 'right_shoulder', 'right_wrist');
    ratios['shoulder_angle_symmetry'] = _calculateSymmetryRatio(leftShoulderAngle, rightShoulderAngle);
    
    return ratios;
  }
  
  Map<String, double> _extractKeypointConfidences(PoseResult pose) {
    final confidences = <String, double>{};
    
    for (final keypoint in pose.keypoints) {
      confidences['${keypoint.name}_confidence'] = keypoint.confidence;
    }
    
    // Average confidence by body region
    final upperBodyKeypoints = ['nose', 'left_eye', 'right_eye', 'left_ear', 'right_ear', 
                               'left_shoulder', 'right_shoulder', 'left_elbow', 'right_elbow', 
                               'left_wrist', 'right_wrist'];
    final lowerBodyKeypoints = ['left_hip', 'right_hip', 'left_knee', 'right_knee', 
                               'left_ankle', 'right_ankle'];
    
    final upperBodyConfidence = upperBodyKeypoints
        .map((name) => pose.getKeypointByName(name)?.confidence ?? 0.0)
        .reduce((a, b) => a + b) / upperBodyKeypoints.length;
    
    final lowerBodyConfidence = lowerBodyKeypoints
        .map((name) => pose.getKeypointByName(name)?.confidence ?? 0.0)
        .reduce((a, b) => a + b) / lowerBodyKeypoints.length;
    
    confidences['upper_body_confidence'] = upperBodyConfidence;
    confidences['lower_body_confidence'] = lowerBodyConfidence;
    
    return confidences;
  }
  
  Map<String, double> _extractOverallMetrics(PoseResult pose) {
    final metrics = <String, double>{};
    
    // Overall confidence
    metrics['overall_confidence'] = pose.confidence;
    
    // Center of mass approximation (weighted by confidence)
    double totalConfidence = 0.0;
    double weightedX = 0.0;
    double weightedY = 0.0;
    
    for (final keypoint in pose.keypoints) {
      final confidence = keypoint.confidence;
      totalConfidence += confidence;
      weightedX += keypoint.x * confidence;
      weightedY += keypoint.y * confidence;
    }
    
    if (totalConfidence > 0) {
      metrics['center_of_mass_x'] = weightedX / totalConfidence;
      metrics['center_of_mass_y'] = weightedY / totalConfidence;
    } else {
      metrics['center_of_mass_x'] = 0.5;
      metrics['center_of_mass_y'] = 0.5;
    }
    
    // Stability metrics
    final leftAnkle = pose.getKeypointByName('left_ankle');
    final rightAnkle = pose.getKeypointByName('right_ankle');
    
    if (leftAnkle != null && rightAnkle != null) {
      final baseWidth = (leftAnkle.x - rightAnkle.x).abs();
      metrics['base_width'] = baseWidth;
      metrics['stability_ratio'] = baseWidth / pose.getDistanceBetweenKeypoints('left_shoulder', 'right_shoulder');
    }
    
    return metrics;
  }
  
  Map<String, double> _extractAngularVelocities(List<PoseResult> poses) {
    final velocities = <String, double>{};
    
    if (poses.length < 2) return velocities;
    
    // Calculate angular velocities for key joints
    final jointAngles = <String, List<double>>{};
    
    for (final pose in poses) {
      final angles = _extractJointAngles(pose);
      for (final entry in angles.entries) {
        jointAngles.putIfAbsent(entry.key, () => []).add(entry.value);
      }
    }
    
    // Calculate velocities
    for (final entry in jointAngles.entries) {
      if (entry.value.length >= 2) {
        final velocity = _calculateAngularVelocity(entry.value, poses);
        velocities['${entry.key}_velocity'] = velocity;
      }
    }
    
    return velocities;
  }
  
  Map<String, double> _extractDurationFeatures(List<PoseResult> poses) {
    final features = <String, double>{};
    
    if (poses.isEmpty) return features;
    
    final duration = poses.last.timestamp.difference(poses.first.timestamp);
    features['duration_ms'] = duration.inMilliseconds.toDouble();
    features['duration_seconds'] = duration.inSeconds.toDouble();
    
    // Frame rate
    features['frame_rate'] = poses.length / (duration.inMilliseconds / 1000.0);
    
    return features;
  }
  
  double _calculateAngle(PoseResult pose, String center, String point1, String point2) {
    final angle = pose.getAngleBetweenKeypoints(center, point1, point2);
    return angle.isNaN ? 0.0 : angle;
  }
  
  double _calculateSymmetryRatio(double left, double right) {
    if (left == 0 && right == 0) return 1.0;
    if (left == 0 || right == 0) return 0.0;
    
    final ratio = math.min(left, right) / math.max(left, right);
    return ratio.isNaN ? 1.0 : ratio;
  }
  
  double _calculateStandardDeviation(List<double> values) {
    if (values.isEmpty) return 0.0;
    
    final mean = values.reduce((a, b) => a + b) / values.length;
    final variance = values.map((v) => math.pow(v - mean, 2)).reduce((a, b) => a + b) / values.length;
    
    return math.sqrt(variance);
  }
  
  double _calculateAngularVelocity(List<double> angles, List<PoseResult> poses) {
    if (angles.length < 2 || poses.length < 2) return 0.0;
    
    double totalVelocity = 0.0;
    int validIntervals = 0;
    
    for (int i = 1; i < angles.length; i++) {
      final timeDiff = poses[i].timestamp.difference(poses[i - 1].timestamp);
      if (timeDiff.inMilliseconds > 0) {
        final angleDiff = angles[i] - angles[i - 1];
        final velocity = angleDiff / (timeDiff.inMilliseconds / 1000.0);
        totalVelocity += velocity.abs();
        validIntervals++;
      }
    }
    
    return validIntervals > 0 ? totalVelocity / validIntervals : 0.0;
  }
}