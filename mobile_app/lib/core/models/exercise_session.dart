import 'exercise_type.dart';
import 'feedback_result.dart';
import 'pose_result.dart';

enum SessionStatus {
  active,
  paused,
  completed,
  cancelled,
}

class ExerciseRep {
  final int repNumber;
  final DateTime startTime;
  final DateTime endTime;
  final Duration duration;
  final List<FeedbackResult> feedbacks;
  final List<PoseResult> poseSequence;
  final double overallScore;
  final Map<String, dynamic> metrics;

  const ExerciseRep({
    required this.repNumber,
    required this.startTime,
    required this.endTime,
    required this.duration,
    required this.feedbacks,
    required this.poseSequence,
    required this.overallScore,
    required this.metrics,
  });

  int get feedbackCount => feedbacks.length;
  int get criticalFaults => feedbacks.where((f) => f.severity == SeverityLevel.critical).length;
  int get majorFaults => feedbacks.where((f) => f.severity == SeverityLevel.major).length;
  int get minorFaults => feedbacks.where((f) => f.severity == SeverityLevel.minor).length;

  Map<String, dynamic> toJson() {
    return {
      'rep_number': repNumber,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime.toIso8601String(),
      'duration_ms': duration.inMilliseconds,
      'feedbacks': feedbacks.map((f) => f.toJson()).toList(),
      'pose_sequence': poseSequence.map((p) => p.toJson()).toList(),
      'overall_score': overallScore,
      'metrics': metrics,
    };
  }

  factory ExerciseRep.fromJson(Map<String, dynamic> json) {
    return ExerciseRep(
      repNumber: json['rep_number'] as int,
      startTime: DateTime.parse(json['start_time'] as String),
      endTime: DateTime.parse(json['end_time'] as String),
      duration: Duration(milliseconds: json['duration_ms'] as int),
      feedbacks: (json['feedbacks'] as List)
          .map((f) => FeedbackResult.fromJson(f as Map<String, dynamic>))
          .toList(),
      poseSequence: (json['pose_sequence'] as List)
          .map((p) => PoseResult.fromJson(p as Map<String, dynamic>))
          .toList(),
      overallScore: (json['overall_score'] as num).toDouble(),
      metrics: Map<String, dynamic>.from(json['metrics']),
    );
  }
}

class ExerciseSession {
  final String id;
  final ExerciseType exerciseType;
  final DateTime startTime;
  final DateTime? endTime;
  final SessionStatus status;
  final String cameraPreset;
  final Map<String, dynamic> calibrationData;
  final List<ExerciseRep> reps;
  final List<FeedbackResult> realTimeFeedbacks;
  final Map<String, dynamic> sessionMetrics;
  final String? cloudAnalysisId;

  const ExerciseSession({
    required this.id,
    required this.exerciseType,
    required this.startTime,
    this.endTime,
    required this.status,
    required this.cameraPreset,
    required this.calibrationData,
    required this.reps,
    required this.realTimeFeedbacks,
    required this.sessionMetrics,
    this.cloudAnalysisId,
  });

  Duration get duration {
    final end = endTime ?? DateTime.now();
    return end.difference(startTime);
  }

  int get totalReps => reps.length;
  int get totalFeedbacks => realTimeFeedbacks.length;
  
  double get averageRepScore {
    if (reps.isEmpty) return 0.0;
    return reps.map((r) => r.overallScore).reduce((a, b) => a + b) / reps.length;
  }

  int get totalCriticalFaults => reps.fold(0, (sum, rep) => sum + rep.criticalFaults);
  int get totalMajorFaults => reps.fold(0, (sum, rep) => sum + rep.majorFaults);
  int get totalMinorFaults => reps.fold(0, (sum, rep) => sum + rep.minorFaults);

  List<FeedbackResult> get uniqueFaults {
    final faultTypes = <FaultType>{};
    final uniqueFeedbacks = <FeedbackResult>[];
    
    for (final feedback in realTimeFeedbacks) {
      if (!faultTypes.contains(feedback.faultType)) {
        faultTypes.add(feedback.faultType);
        uniqueFeedbacks.add(feedback);
      }
    }
    
    return uniqueFeedbacks;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'exercise_type': exerciseType.name,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime?.toIso8601String(),
      'status': status.name,
      'camera_preset': cameraPreset,
      'calibration_data': calibrationData,
      'reps': reps.map((r) => r.toJson()).toList(),
      'real_time_feedbacks': realTimeFeedbacks.map((f) => f.toJson()).toList(),
      'session_metrics': sessionMetrics,
      'cloud_analysis_id': cloudAnalysisId,
    };
  }

  factory ExerciseSession.fromJson(Map<String, dynamic> json) {
    return ExerciseSession(
      id: json['id'] as String,
      exerciseType: ExerciseType.values.firstWhere(
        (e) => e.name == json['exercise_type'],
      ),
      startTime: DateTime.parse(json['start_time'] as String),
      endTime: json['end_time'] != null 
          ? DateTime.parse(json['end_time'] as String) 
          : null,
      status: SessionStatus.values.firstWhere(
        (e) => e.name == json['status'],
      ),
      cameraPreset: json['camera_preset'] as String,
      calibrationData: Map<String, dynamic>.from(json['calibration_data']),
      reps: (json['reps'] as List)
          .map((r) => ExerciseRep.fromJson(r as Map<String, dynamic>))
          .toList(),
      realTimeFeedbacks: (json['real_time_feedbacks'] as List)
          .map((f) => FeedbackResult.fromJson(f as Map<String, dynamic>))
          .toList(),
      sessionMetrics: Map<String, dynamic>.from(json['session_metrics']),
      cloudAnalysisId: json['cloud_analysis_id'] as String?,
    );
  }
}