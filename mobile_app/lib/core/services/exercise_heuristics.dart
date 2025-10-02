import 'dart:math' as math;
import '../models/pose_result.dart';
import '../models/fault_type.dart';
import '../models/exercise_type.dart';
import '../models/feedback_result.dart';
import 'feature_extraction_service.dart';

class ExerciseHeuristics {
  final FeatureExtractionService _featureExtractor = FeatureExtractionService();
  
  /// Analyze a single pose for exercise-specific faults
  List<FeedbackResult> analyzePose(PoseResult pose, ExerciseType exerciseType, Map<String, dynamic> calibrationData) {
    switch (exerciseType) {
      case ExerciseType.squat:
        return _analyzeSquat(pose, calibrationData);
      case ExerciseType.pushup:
        return _analyzePushup(pose, calibrationData);
      case ExerciseType.plank:
        return _analyzePlank(pose, calibrationData);
      case ExerciseType.hipHinge:
        return _analyzeHipHinge(pose, calibrationData);
      case ExerciseType.gluteBridge:
        return _analyzeGluteBridge(pose, calibrationData);
      case ExerciseType.deadBug:
        return _analyzeDeadBug(pose, calibrationData);
      case ExerciseType.shoulderRotation:
        return _analyzeShoulderRotation(pose, calibrationData);
    }
  }
  
  /// Analyze a sequence of poses for rep-level faults
  List<FeedbackResult> analyzeRep(List<PoseResult> poses, ExerciseType exerciseType, Map<String, dynamic> calibrationData) {
    if (poses.isEmpty) return [];
    
    switch (exerciseType) {
      case ExerciseType.squat:
        return _analyzeSquatRep(poses, calibrationData);
      case ExerciseType.pushup:
        return _analyzePushupRep(poses, calibrationData);
      case ExerciseType.plank:
        return _analyzePlankRep(poses, calibrationData);
      case ExerciseType.hipHinge:
        return _analyzeHipHingeRep(poses, calibrationData);
      case ExerciseType.gluteBridge:
        return _analyzeGluteBridgeRep(poses, calibrationData);
      case ExerciseType.deadBug:
        return _analyzeDeadBugRep(poses, calibrationData);
      case ExerciseType.shoulderRotation:
        return _analyzeShoulderRotationRep(poses, calibrationData);
    }
  }
  
  // SQUAT ANALYSIS
  List<FeedbackResult> _analyzeSquat(PoseResult pose, Map<String, dynamic> calibrationData) {
    final faults = <FeedbackResult>[];
    final features = _featureExtractor.extractPerFrameFeatures(pose);
    
    // Knee valgus detection
    final kneeValgus = _detectKneeValgus(pose);
    if (kneeValgus > 0.1) { // 10% deviation threshold
      faults.add(_createFeedback(
        FaultType.kneeValgus,
        kneeValgus,
        {'deviation_ratio': kneeValgus},
        pose.timestamp,
      ));
    }
    
    // Back rounding detection
    final backRounding = _detectBackRounding(pose);
    if (backRounding > 0.15) { // 15% threshold
      faults.add(_createFeedback(
        FaultType.backRounding,
        backRounding,
        {'rounding_ratio': backRounding},
        pose.timestamp,
      ));
    }
    
    // Forward lean detection
    final forwardLean = _detectForwardLean(pose);
    if (forwardLean > 0.2) { // 20% threshold
      faults.add(_createFeedback(
        FaultType.noseOverToes,
        forwardLean,
        {'lean_ratio': forwardLean},
        pose.timestamp,
      ));
    }
    
    return faults;
  }
  
  List<FeedbackResult> _analyzeSquatRep(List<PoseResult> poses, Map<String, dynamic> calibrationData) {
    final faults = <FeedbackResult>[];
    final features = _featureExtractor.extractTemporalFeatures(poses);
    
    // Shallow squat detection
    final maxHipAngle = features['avg_hip_angle_max'] ?? 0.0;
    if (maxHipAngle < 90.0) { // Less than 90 degrees
      faults.add(_createFeedback(
        FaultType.squatShallow,
        (90.0 - maxHipAngle) / 90.0,
        {'max_hip_angle': maxHipAngle, 'target_angle': 90.0},
        poses.first.timestamp,
      ));
    }
    
    // Asymmetrical squat detection
    final hipAngleSymmetry = features['hip_angle_symmetry_mean'] ?? 1.0;
    if (hipAngleSymmetry < 0.8) { // Less than 80% symmetry
      faults.add(_createFeedback(
        FaultType.asymmetricalSquat,
        1.0 - hipAngleSymmetry,
        {'symmetry_ratio': hipAngleSymmetry},
        poses.first.timestamp,
      ));
    }
    
    return faults;
  }
  
  // PUSHUP ANALYSIS
  List<FeedbackResult> _analyzePushup(PoseResult pose, Map<String, dynamic> calibrationData) {
    final faults = <FeedbackResult>[];
    
    // Back sagging detection
    final backSagging = _detectBackSagging(pose);
    if (backSagging > 0.1) { // 10% threshold
      faults.add(_createFeedback(
        FaultType.backSagging,
        backSagging,
        {'sag_ratio': backSagging},
        pose.timestamp,
      ));
    }
    
    // Head dropping detection
    final headDropping = _detectHeadDropping(pose);
    if (headDropping > 0.15) { // 15% threshold
      faults.add(_createFeedback(
        FaultType.headDropping,
        headDropping,
        {'drop_ratio': headDropping},
        pose.timestamp,
      ));
    }
    
    return faults;
  }
  
  List<FeedbackResult> _analyzePushupRep(List<PoseResult> poses, Map<String, dynamic> calibrationData) {
    final faults = <FeedbackResult>[];
    final features = _featureExtractor.extractTemporalFeatures(poses);
    
    // Incomplete pushup detection
    final minElbowAngle = features['avg_elbow_angle_min'] ?? 180.0;
    if (minElbowAngle > 90.0) { // Elbow angle should be less than 90 degrees
      faults.add(_createFeedback(
        FaultType.pushupIncomplete,
        (minElbowAngle - 90.0) / 90.0,
        {'min_elbow_angle': minElbowAngle, 'target_angle': 90.0},
        poses.first.timestamp,
      ));
    }
    
    return faults;
  }
  
  // PLANK ANALYSIS
  List<FeedbackResult> _analyzePlank(PoseResult pose, Map<String, dynamic> calibrationData) {
    final faults = <FeedbackResult>[];
    
    // Hip sagging detection
    final hipSagging = _detectHipSagging(pose);
    if (hipSagging > 0.1) { // 10% threshold
      faults.add(_createFeedback(
        FaultType.plankSagging,
        hipSagging,
        {'sag_ratio': hipSagging},
        pose.timestamp,
      ));
    }
    
    // Back rounding detection
    final backRounding = _detectBackRounding(pose);
    if (backRounding > 0.15) { // 15% threshold
      faults.add(_createFeedback(
        FaultType.plankRounding,
        backRounding,
        {'rounding_ratio': backRounding},
        pose.timestamp,
      ));
    }
    
    return faults;
  }
  
  List<FeedbackResult> _analyzePlankRep(List<PoseResult> poses, Map<String, dynamic> calibrationData) {
    final faults = <FeedbackResult>[];
    
    // Plank is primarily about maintaining position, so rep-level analysis
    // focuses on consistency and duration
    final duration = poses.last.timestamp.difference(poses.first.timestamp);
    if (duration.inSeconds < 10) { // Minimum 10 seconds
      faults.add(_createFeedback(
        FaultType.plankSagging, // Using existing fault type for duration
        1.0,
        {'duration_seconds': duration.inSeconds, 'target_duration': 10},
        poses.first.timestamp,
      ));
    }
    
    return faults;
  }
  
  // HIP HINGE ANALYSIS
  List<FeedbackResult> _analyzeHipHinge(PoseResult pose, Map<String, dynamic> calibrationData) {
    final faults = <FeedbackResult>[];
    
    // Back rounding detection
    final backRounding = _detectBackRounding(pose);
    if (backRounding > 0.15) { // 15% threshold
      faults.add(_createFeedback(
        FaultType.backRoundingHinge,
        backRounding,
        {'rounding_ratio': backRounding},
        pose.timestamp,
      ));
    }
    
    return faults;
  }
  
  List<FeedbackResult> _analyzeHipHingeRep(List<PoseResult> poses, Map<String, dynamic> calibrationData) {
    final faults = <FeedbackResult>[];
    final features = _featureExtractor.extractTemporalFeatures(poses);
    
    // Insufficient hip hinge detection
    final minHipAngle = features['avg_hip_angle_min'] ?? 180.0;
    if (minHipAngle > 120.0) { // Hip should flex more than 60 degrees
      faults.add(_createFeedback(
        FaultType.hipHingeInsufficient,
        (minHipAngle - 120.0) / 60.0,
        {'min_hip_angle': minHipAngle, 'target_angle': 120.0},
        poses.first.timestamp,
      ));
    }
    
    return faults;
  }
  
  // GLUTE BRIDGE ANALYSIS
  List<FeedbackResult> _analyzeGluteBridge(PoseResult pose, Map<String, dynamic> calibrationData) {
    final faults = <FeedbackResult>[];
    
    // Hip drop detection
    final hipDrop = _detectHipDrop(pose);
    if (hipDrop > 0.1) { // 10% threshold
      faults.add(_createFeedback(
        FaultType.hipDrop,
        hipDrop,
        {'drop_ratio': hipDrop},
        pose.timestamp,
      ));
    }
    
    return faults;
  }
  
  List<FeedbackResult> _analyzeGluteBridgeRep(List<PoseResult> poses, Map<String, dynamic> calibrationData) {
    final faults = <FeedbackResult>[];
    final features = _featureExtractor.extractTemporalFeatures(poses);
    
    // Incomplete bridge detection
    final maxHipAngle = features['avg_hip_angle_max'] ?? 0.0;
    if (maxHipAngle < 170.0) { // Should reach near full extension
      faults.add(_createFeedback(
        FaultType.bridgeIncomplete,
        (170.0 - maxHipAngle) / 170.0,
        {'max_hip_angle': maxHipAngle, 'target_angle': 170.0},
        poses.first.timestamp,
      ));
    }
    
    return faults;
  }
  
  // DEAD BUG ANALYSIS
  List<FeedbackResult> _analyzeDeadBug(PoseResult pose, Map<String, dynamic> calibrationData) {
    final faults = <FeedbackResult>[];
    
    // Rib flare detection
    final ribFlare = _detectRibFlare(pose);
    if (ribFlare > 0.1) { // 10% threshold
      faults.add(_createFeedback(
        FaultType.deadBugRibFlare,
        ribFlare,
        {'flare_ratio': ribFlare},
        pose.timestamp,
      ));
    }
    
    return faults;
  }
  
  List<FeedbackResult> _analyzeDeadBugRep(List<PoseResult> poses, Map<String, dynamic> calibrationData) {
    final faults = <FeedbackResult>[];
    
    // Dead bug is primarily about maintaining position during movement
    // Rep-level analysis focuses on consistency
    return faults;
  }
  
  // SHOULDER ROTATION ANALYSIS
  List<FeedbackResult> _analyzeShoulderRotation(PoseResult pose, Map<String, dynamic> calibrationData) {
    final faults = <FeedbackResult>[];
    
    // Shoulder compensation detection
    final compensation = _detectShoulderCompensation(pose);
    if (compensation > 0.15) { // 15% threshold
      faults.add(_createFeedback(
        FaultType.shoulderCompensation,
        compensation,
        {'compensation_ratio': compensation},
        pose.timestamp,
      ));
    }
    
    return faults;
  }
  
  List<FeedbackResult> _analyzeShoulderRotationRep(List<PoseResult> poses, Map<String, dynamic> calibrationData) {
    final faults = <FeedbackResult>[];
    final features = _featureExtractor.extractTemporalFeatures(poses);
    
    // Incomplete rotation detection
    final shoulderAngleRange = features['avg_shoulder_angle_range'] ?? 0.0;
    if (shoulderAngleRange < 90.0) { // Should have significant range
      faults.add(_createFeedback(
        FaultType.shoulderRotationIncomplete,
        (90.0 - shoulderAngleRange) / 90.0,
        {'angle_range': shoulderAngleRange, 'target_range': 90.0},
        poses.first.timestamp,
      ));
    }
    
    return faults;
  }
  
  // DETECTION HELPER METHODS
  double _detectKneeValgus(PoseResult pose) {
    final leftKnee = pose.getKeypointByName('left_knee');
    final rightKnee = pose.getKeypointByName('right_knee');
    final leftAnkle = pose.getKeypointByName('left_ankle');
    final rightAnkle = pose.getKeypointByName('right_ankle');
    
    if (leftKnee == null || rightKnee == null || leftAnkle == null || rightAnkle == null) {
      return 0.0;
    }
    
    // Calculate knee-to-ankle alignment
    final leftAlignment = (leftKnee.x - leftAnkle.x).abs();
    final rightAlignment = (rightKnee.x - rightAnkle.x).abs();
    
    // Return maximum deviation
    return math.max(leftAlignment, rightAlignment);
  }
  
  double _detectBackRounding(PoseResult pose) {
    final leftShoulder = pose.getKeypointByName('left_shoulder');
    final rightShoulder = pose.getKeypointByName('right_shoulder');
    final leftHip = pose.getKeypointByName('left_hip');
    final rightHip = pose.getKeypointByName('right_hip');
    
    if (leftShoulder == null || rightShoulder == null || leftHip == null || rightHip == null) {
      return 0.0;
    }
    
    // Calculate shoulder-to-hip alignment
    final shoulderCenterY = (leftShoulder.y + rightShoulder.y) / 2;
    final hipCenterY = (leftHip.y + rightHip.y) / 2;
    
    // Check for excessive forward curve
    final curve = shoulderCenterY - hipCenterY;
    return math.max(0.0, curve);
  }
  
  double _detectForwardLean(PoseResult pose) {
    final nose = pose.getKeypointByName('nose');
    final leftAnkle = pose.getKeypointByName('left_ankle');
    final rightAnkle = pose.getKeypointByName('right_ankle');
    
    if (nose == null || leftAnkle == null || rightAnkle == null) {
      return 0.0;
    }
    
    final ankleCenterX = (leftAnkle.x + rightAnkle.x) / 2;
    final lean = (nose.x - ankleCenterX).abs();
    
    return lean;
  }
  
  double _detectBackSagging(PoseResult pose) {
    final leftShoulder = pose.getKeypointByName('left_shoulder');
    final rightShoulder = pose.getKeypointByName('right_shoulder');
    final leftHip = pose.getKeypointByName('left_hip');
    final rightHip = pose.getKeypointByName('right_hip');
    
    if (leftShoulder == null || rightShoulder == null || leftHip == null || rightHip == null) {
      return 0.0;
    }
    
    final shoulderCenterY = (leftShoulder.y + rightShoulder.y) / 2;
    final hipCenterY = (leftHip.y + rightHip.y) / 2;
    
    // Check for excessive sag
    final sag = hipCenterY - shoulderCenterY;
    return math.max(0.0, sag);
  }
  
  double _detectHeadDropping(PoseResult pose) {
    final nose = pose.getKeypointByName('nose');
    final leftShoulder = pose.getKeypointByName('left_shoulder');
    final rightShoulder = pose.getKeypointByName('right_shoulder');
    
    if (nose == null || leftShoulder == null || rightShoulder == null) {
      return 0.0;
    }
    
    final shoulderCenterY = (leftShoulder.y + rightShoulder.y) / 2;
    final drop = nose.y - shoulderCenterY;
    
    return math.max(0.0, drop);
  }
  
  double _detectHipSagging(PoseResult pose) {
    final leftShoulder = pose.getKeypointByName('left_shoulder');
    final rightShoulder = pose.getKeypointByName('right_shoulder');
    final leftHip = pose.getKeypointByName('left_hip');
    final rightHip = pose.getKeypointByName('right_hip');
    final leftAnkle = pose.getKeypointByName('left_ankle');
    final rightAnkle = pose.getKeypointByName('right_ankle');
    
    if (leftShoulder == null || rightShoulder == null || leftHip == null || 
        rightHip == null || leftAnkle == null || rightAnkle == null) {
      return 0.0;
    }
    
    // Check if hips are below the line between shoulders and ankles
    final shoulderCenterY = (leftShoulder.y + rightShoulder.y) / 2;
    final hipCenterY = (leftHip.y + rightHip.y) / 2;
    final ankleCenterY = (leftAnkle.y + rightAnkle.y) / 2;
    
    // Calculate expected hip position
    final expectedHipY = shoulderCenterY + (ankleCenterY - shoulderCenterY) * 0.5;
    final sag = hipCenterY - expectedHipY;
    
    return math.max(0.0, sag);
  }
  
  double _detectHipDrop(PoseResult pose) {
    // Similar to hip sagging but for glute bridge
    final leftHip = pose.getKeypointByName('left_hip');
    final rightHip = pose.getKeypointByName('right_hip');
    final leftKnee = pose.getKeypointByName('left_knee');
    final rightKnee = pose.getKeypointByName('right_knee');
    
    if (leftHip == null || rightHip == null || leftKnee == null || rightKnee == null) {
      return 0.0;
    }
    
    final hipCenterY = (leftHip.y + rightHip.y) / 2;
    final kneeCenterY = (leftKnee.y + rightKnee.y) / 2;
    
    // In a proper glute bridge, hips should be higher than knees
    final drop = kneeCenterY - hipCenterY;
    return math.max(0.0, drop);
  }
  
  double _detectRibFlare(PoseResult pose) {
    final leftShoulder = pose.getKeypointByName('left_shoulder');
    final rightShoulder = pose.getKeypointByName('right_shoulder');
    final leftHip = pose.getKeypointByName('left_hip');
    final rightHip = pose.getKeypointByName('right_hip');
    
    if (leftShoulder == null || rightShoulder == null || leftHip == null || rightHip == null) {
      return 0.0;
    }
    
    // Check for excessive rib cage expansion
    final shoulderWidth = (leftShoulder.x - rightShoulder.x).abs();
    final hipWidth = (leftHip.x - rightHip.x).abs();
    
    final flare = (shoulderWidth - hipWidth) / hipWidth;
    return math.max(0.0, flare);
  }
  
  double _detectShoulderCompensation(PoseResult pose) {
    final leftShoulder = pose.getKeypointByName('left_shoulder');
    final rightShoulder = pose.getKeypointByName('right_shoulder');
    final leftElbow = pose.getKeypointByName('left_elbow');
    final rightElbow = pose.getKeypointByName('right_elbow');
    
    if (leftShoulder == null || rightShoulder == null || leftElbow == null || rightElbow == null) {
      return 0.0;
    }
    
    // Check for excessive shoulder elevation during rotation
    final leftElevation = leftShoulder.y - leftElbow.y;
    final rightElevation = rightShoulder.y - rightElbow.y;
    
    final compensation = math.max(leftElevation, rightElevation);
    return math.max(0.0, compensation);
  }
  
  FeedbackResult _createFeedback(FaultType faultType, double severity, Map<String, dynamic> evidence, DateTime timestamp) {
    final confidence = math.min(0.95, 0.5 + severity * 0.5); // Convert severity to confidence
    
    return FeedbackResult(
      faultType: faultType,
      severity: faultType.getDefaultSeverity(),
      confidence: confidence,
      message: faultType.description,
      correctiveTips: faultType.correctiveTips,
      timestamp: timestamp,
      evidence: evidence,
    );
  }
}