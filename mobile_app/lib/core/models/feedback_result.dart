import 'fault_type.dart';
import 'exercise_type.dart';

class FeedbackResult {
  final FaultType faultType;
  final SeverityLevel severity;
  final double confidence;
  final String message;
  final List<String> correctiveTips;
  final DateTime timestamp;
  final Map<String, dynamic> evidence;

  const FeedbackResult({
    required this.faultType,
    required this.severity,
    required this.confidence,
    required this.message,
    required this.correctiveTips,
    required this.timestamp,
    required this.evidence,
  });

  bool get isRealTimeEligible {
    return (severity == SeverityLevel.major || severity == SeverityLevel.critical) &&
           confidence >= 0.9;
  }

  String get audioMessage {
    switch (faultType) {
      case FaultType.squatShallow:
        return 'Go deeper';
      case FaultType.kneeValgus:
        return 'Knees out';
      case FaultType.kneeVarus:
        return 'Knees in';
      case FaultType.backRounding:
        return 'Chest up';
      case FaultType.noseOverToes:
        return 'Sit back';
      case FaultType.heelLift:
        return 'Weight on heels';
      case FaultType.pushupIncomplete:
        return 'Go lower';
      case FaultType.backSagging:
        return 'Core tight';
      case FaultType.plankSagging:
        return 'Hips up';
      case FaultType.plankRounding:
        return 'Straight line';
      case FaultType.hipHingeInsufficient:
        return 'Hinge more';
      case FaultType.backRoundingHinge:
        return 'Chest up';
      default:
        return 'Check form';
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'fault_type': faultType.name,
      'severity': severity.value,
      'confidence': confidence,
      'message': message,
      'corrective_tips': correctiveTips,
      'timestamp': timestamp.toIso8601String(),
      'evidence': evidence,
    };
  }

  factory FeedbackResult.fromJson(Map<String, dynamic> json) {
    return FeedbackResult(
      faultType: FaultType.values.firstWhere(
        (e) => e.name == json['fault_type'],
      ),
      severity: SeverityLevel.values.firstWhere(
        (e) => e.value == json['severity'],
      ),
      confidence: (json['confidence'] as num).toDouble(),
      message: json['message'] as String,
      correctiveTips: List<String>.from(json['corrective_tips']),
      timestamp: DateTime.parse(json['timestamp'] as String),
      evidence: Map<String, dynamic>.from(json['evidence']),
    );
  }

  @override
  String toString() {
    return 'FeedbackResult(fault: ${faultType.displayName}, severity: ${severity.displayName}, confidence: ${(confidence * 100).toStringAsFixed(1)}%)';
  }
}