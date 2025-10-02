import 'dart:math' as math;
import '../models/pose_result.dart';
import '../models/pose_keypoint.dart';

class PosePreprocessingService {
  static const double _smoothingAlpha = 0.1;
  static const int _interpolationThreshold = 5; // frames
  static const double _minConfidenceThreshold = 0.3;

  // One-euro filter parameters
  static const double _minCutoff = 1.0;
  static const double _beta = 0.007;
  static const double _derivativeCutoff = 1.0;

  final Map<String, OneEuroFilter> _filters = {};

  /// Normalize pose coordinates by shoulder width or hip height
  PoseResult normalizePose(PoseResult pose) {
    final keypoints = List<PoseKeypoint>.from(pose.keypoints);
    
    // Calculate normalization factor based on shoulder width
    final leftShoulder = pose.getKeypointByName('left_shoulder');
    final rightShoulder = pose.getKeypointByName('right_shoulder');
    
    double normalizationFactor = 1.0;
    
    if (leftShoulder != null && rightShoulder != null && 
        leftShoulder.confidence > _minConfidenceThreshold && 
        rightShoulder.confidence > _minConfidenceThreshold) {
      final shoulderWidth = pose.getDistanceBetweenKeypoints('left_shoulder', 'right_shoulder');
      if (shoulderWidth > 0) {
        normalizationFactor = 1.0 / shoulderWidth;
      }
    }
    
    // Apply normalization to all keypoints
    for (int i = 0; i < keypoints.length; i++) {
      keypoints[i] = PoseKeypoint(
        id: keypoints[i].id,
        x: keypoints[i].x * normalizationFactor,
        y: keypoints[i].y * normalizationFactor,
        confidence: keypoints[i].confidence,
        name: keypoints[i].name,
      );
    }
    
    return PoseResult(
      keypoints: keypoints,
      confidence: pose.confidence,
      timestamp: pose.timestamp,
    );
  }

  /// Apply one-euro filter for smoothing
  PoseResult smoothPose(PoseResult pose) {
    final smoothedKeypoints = <PoseKeypoint>[];
    
    for (final keypoint in pose.keypoints) {
      final filterKey = '${keypoint.name}_${keypoint.id}';
      
      if (!_filters.containsKey(filterKey)) {
        _filters[filterKey] = OneEuroFilter(
          minCutoff: _minCutoff,
          beta: _beta,
          derivativeCutoff: _derivativeCutoff,
        );
      }
      
      final filter = _filters[filterKey]!;
      
      final smoothedX = filter.filter(keypoint.x, pose.timestamp);
      final smoothedY = filter.filter(keypoint.y, pose.timestamp);
      
      smoothedKeypoints.add(PoseKeypoint(
        id: keypoint.id,
        x: smoothedX,
        y: smoothedY,
        confidence: keypoint.confidence,
        name: keypoint.name,
      ));
    }
    
    return PoseResult(
      keypoints: smoothedKeypoints,
      confidence: pose.confidence,
      timestamp: pose.timestamp,
    );
  }

  /// Fill short occlusions via linear interpolation
  List<PoseResult> interpolateOcclusions(List<PoseResult> poses) {
    if (poses.length < 3) return poses;
    
    final interpolated = <PoseResult>[];
    final numKeypoints = poses.first.keypoints.length;
    
    for (int i = 0; i < poses.length; i++) {
      final pose = poses[i];
      final interpolatedKeypoints = <PoseKeypoint>[];
      
      for (int j = 0; j < numKeypoints; j++) {
        final keypoint = pose.keypoints[j];
        
        // Check if keypoint needs interpolation
        if (keypoint.confidence < _minConfidenceThreshold) {
          final interpolatedKeypoint = _interpolateKeypoint(
            poses, i, j, _interpolationThreshold
          );
          interpolatedKeypoints.add(interpolatedKeypoint);
        } else {
          interpolatedKeypoints.add(keypoint);
        }
      }
      
      interpolated.add(PoseResult(
        keypoints: interpolatedKeypoints,
        confidence: pose.confidence,
        timestamp: pose.timestamp,
      ));
    }
    
    return interpolated;
  }

  PoseKeypoint _interpolateKeypoint(List<PoseResult> poses, int currentIndex, int keypointIndex, int threshold) {
    final currentPose = poses[currentIndex];
    final currentKeypoint = currentPose.keypoints[keypointIndex];
    
    // Find nearest valid keypoints
    PoseKeypoint? beforeKeypoint;
    PoseKeypoint? afterKeypoint;
    
    int beforeIndex = -1;
    int afterIndex = -1;
    
    // Look backwards
    for (int i = currentIndex - 1; i >= 0 && i >= currentIndex - threshold; i--) {
      final keypoint = poses[i].keypoints[keypointIndex];
      if (keypoint.confidence >= _minConfidenceThreshold) {
        beforeKeypoint = keypoint;
        beforeIndex = i;
        break;
      }
    }
    
    // Look forwards
    for (int i = currentIndex + 1; i < poses.length && i <= currentIndex + threshold; i++) {
      final keypoint = poses[i].keypoints[keypointIndex];
      if (keypoint.confidence >= _minConfidenceThreshold) {
        afterKeypoint = keypoint;
        afterIndex = i;
        break;
      }
    }
    
    // Perform interpolation
    if (beforeKeypoint != null && afterKeypoint != null) {
      // Linear interpolation between two points
      final t = (currentIndex - beforeIndex) / (afterIndex - beforeIndex);
      final interpolatedX = beforeKeypoint.x + t * (afterKeypoint.x - beforeKeypoint.x);
      final interpolatedY = beforeKeypoint.y + t * (afterKeypoint.y - beforeKeypoint.y);
      
      return PoseKeypoint(
        id: currentKeypoint.id,
        x: interpolatedX,
        y: interpolatedY,
        confidence: (beforeKeypoint.confidence + afterKeypoint.confidence) / 2,
        name: currentKeypoint.name,
      );
    } else if (beforeKeypoint != null) {
      // Use the last known good position
      return beforeKeypoint;
    } else if (afterKeypoint != null) {
      // Use the next known good position
      return afterKeypoint;
    } else {
      // No valid keypoints found, return original with low confidence
      return currentKeypoint;
    }
  }

  /// Detect and correct mirroring
  PoseResult detectAndCorrectMirroring(PoseResult pose) {
    // Simple heuristic: if left shoulder is to the right of right shoulder, flip
    final leftShoulder = pose.getKeypointByName('left_shoulder');
    final rightShoulder = pose.getKeypointByName('right_shoulder');
    
    if (leftShoulder != null && rightShoulder != null) {
      if (leftShoulder.x > rightShoulder.x) {
        return _flipPose(pose);
      }
    }
    
    return pose;
  }

  PoseResult _flipPose(PoseResult pose) {
    final flippedKeypoints = <PoseKeypoint>[];
    
    for (final keypoint in pose.keypoints) {
      String newName = keypoint.name;
      
      // Flip left/right keypoint names
      if (keypoint.name.contains('left')) {
        newName = keypoint.name.replaceAll('left', 'right');
      } else if (keypoint.name.contains('right')) {
        newName = keypoint.name.replaceAll('right', 'left');
      }
      
      // Flip x-coordinate (assuming center is at 0.5)
      final flippedX = 1.0 - keypoint.x;
      
      flippedKeypoints.add(PoseKeypoint(
        id: keypoint.id,
        x: flippedX,
        y: keypoint.y,
        confidence: keypoint.confidence,
        name: newName,
      ));
    }
    
    return PoseResult(
      keypoints: flippedKeypoints,
      confidence: pose.confidence,
      timestamp: pose.timestamp,
    );
  }

  /// Process a single pose through the full pipeline
  PoseResult processPose(PoseResult pose) {
    PoseResult processed = pose;
    
    // 1. Detect and correct mirroring
    processed = detectAndCorrectMirroring(processed);
    
    // 2. Normalize coordinates
    processed = normalizePose(processed);
    
    // 3. Apply smoothing
    processed = smoothPose(processed);
    
    return processed;
  }

  /// Process a sequence of poses
  List<PoseResult> processPoseSequence(List<PoseResult> poses) {
    // 1. Detect and correct mirroring for each pose
    final mirrorCorrected = poses.map((pose) => detectAndCorrectMirroring(pose)).toList();
    
    // 2. Normalize coordinates
    final normalized = mirrorCorrected.map((pose) => normalizePose(pose)).toList();
    
    // 3. Interpolate occlusions
    final interpolated = interpolateOcclusions(normalized);
    
    // 4. Apply smoothing
    final smoothed = interpolated.map((pose) => smoothPose(pose)).toList();
    
    return smoothed;
  }

  void dispose() {
    _filters.clear();
  }
}

/// One-euro filter implementation for smoothing
class OneEuroFilter {
  final double minCutoff;
  final double beta;
  final double derivativeCutoff;
  
  double _x = 0.0;
  double _dx = 0.0;
  double _lastTimestamp = 0.0;
  
  OneEuroFilter({
    required this.minCutoff,
    required this.beta,
    required this.derivativeCutoff,
  });

  double filter(double value, DateTime timestamp) {
    final timestampMs = timestamp.millisecondsSinceEpoch.toDouble();
    
    if (_lastTimestamp == 0.0) {
      _lastTimestamp = timestampMs;
      _x = value;
      return value;
    }
    
    final dt = (timestampMs - _lastTimestamp) / 1000.0;
    _lastTimestamp = timestampMs;
    
    // Estimate velocity
    final dx = (value - _x) / dt;
    _dx = _dx + dt * (dx - _dx);
    
    // Calculate cutoff frequency
    final cutoff = minCutoff + beta * _dx.abs();
    
    // Apply low-pass filter
    final alpha = _alpha(cutoff, dt);
    _x = _x + alpha * (value - _x);
    
    return _x;
  }
  
  double _alpha(double cutoff, double dt) {
    final tau = 1.0 / (2 * math.pi * cutoff);
    return 1.0 / (1.0 + tau / dt);
  }
}