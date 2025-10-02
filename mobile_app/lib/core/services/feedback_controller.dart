import 'dart:async';
import '../models/feedback_result.dart';
import '../models/exercise_type.dart';
import '../models/fault_type.dart';
import 'exercise_heuristics.dart';

class FeedbackController {
  final ExerciseHeuristics _heuristics = ExerciseHeuristics();
  
  // Conservative thresholds for real-time feedback
  static const double _criticalConfidenceThreshold = 0.95;
  static const double _majorConfidenceThreshold = 0.90;
  static const Duration _persistenceWindow = Duration(milliseconds: 500);
  static const Duration _suppressionCooldown = Duration(seconds: 10);
  static const int _maxCorrectionsPerMinute = 3;
  
  // Per-exercise specific settings
  final Map<ExerciseType, ExerciseFeedbackSettings> _exerciseSettings = {
    ExerciseType.squat: ExerciseFeedbackSettings(
      cooldown: const Duration(seconds: 15),
      maxCorrectionsPerMinute: 2,
      persistenceWindow: const Duration(milliseconds: 700),
    ),
    ExerciseType.pushup: ExerciseFeedbackSettings(
      cooldown: const Duration(seconds: 12),
      maxCorrectionsPerMinute: 3,
      persistenceWindow: const Duration(milliseconds: 600),
    ),
    ExerciseType.plank: ExerciseFeedbackSettings(
      cooldown: const Duration(seconds: 20),
      maxCorrectionsPerMinute: 1,
      persistenceWindow: const Duration(milliseconds: 1000),
    ),
    ExerciseType.hipHinge: ExerciseFeedbackSettings(
      cooldown: const Duration(seconds: 15),
      maxCorrectionsPerMinute: 2,
      persistenceWindow: const Duration(milliseconds: 700),
    ),
    ExerciseType.gluteBridge: ExerciseFeedbackSettings(
      cooldown: const Duration(seconds: 10),
      maxCorrectionsPerMinute: 3,
      persistenceWindow: const Duration(milliseconds: 500),
    ),
    ExerciseType.deadBug: ExerciseFeedbackSettings(
      cooldown: const Duration(seconds: 12),
      maxCorrectionsPerMinute: 2,
      persistenceWindow: const Duration(milliseconds: 600),
    ),
    ExerciseType.shoulderRotation: ExerciseFeedbackSettings(
      cooldown: const Duration(seconds: 8),
      maxCorrectionsPerMinute: 4,
      persistenceWindow: const Duration(milliseconds: 400),
    ),
  };
  
  // State tracking
  final Map<FaultType, DateTime> _lastFeedbackTime = {};
  final Map<FaultType, List<DateTime>> _recentFeedbacks = {};
  final List<DateTime> _allRecentFeedbacks = [];
  
  /// Process pose analysis and determine if real-time feedback should be given
  List<FeedbackResult> processPoseAnalysis(
    List<FeedbackResult> detectedFaults,
    ExerciseType exerciseType,
    DateTime currentTime,
  ) {
    final eligibleFeedbacks = <FeedbackResult>[];
    
    for (final fault in detectedFaults) {
      if (_shouldEmitRealTimeFeedback(fault, exerciseType, currentTime)) {
        eligibleFeedbacks.add(fault);
      }
    }
    
    // Update tracking state
    for (final feedback in eligibleFeedbacks) {
      _updateFeedbackTracking(feedback, currentTime);
    }
    
    return eligibleFeedbacks;
  }
  
  /// Process rep analysis for after-session feedback
  List<FeedbackResult> processRepAnalysis(
    List<FeedbackResult> detectedFaults,
    ExerciseType exerciseType,
    DateTime currentTime,
  ) {
    // For rep-level analysis, we're more permissive but still conservative
    final eligibleFeedbacks = <FeedbackResult>[];
    
    for (final fault in detectedFaults) {
      if (_shouldIncludeInRepAnalysis(fault)) {
        eligibleFeedbacks.add(fault);
      }
    }
    
    return eligibleFeedbacks;
  }
  
  bool _shouldEmitRealTimeFeedback(FeedbackResult fault, ExerciseType exerciseType, DateTime currentTime) {
    final settings = _exerciseSettings[exerciseType]!;
    
    // 1. Check severity and confidence thresholds
    if (!_meetsRealTimeThresholds(fault)) {
      return false;
    }
    
    // 2. Check if within suppression cooldown
    if (_isWithinSuppressionCooldown(fault.faultType, currentTime, settings.cooldown)) {
      return false;
    }
    
    // 3. Check rate limiting
    if (_exceedsRateLimit(currentTime, settings.maxCorrectionsPerMinute)) {
      return false;
    }
    
    // 4. Check persistence requirement
    if (!_hasPersistedLongEnough(fault, settings.persistenceWindow)) {
      return false;
    }
    
    // 5. Check for conflicting feedbacks
    if (_hasConflictingFeedback(fault)) {
      return false;
    }
    
    return true;
  }
  
  bool _shouldIncludeInRepAnalysis(FeedbackResult fault) {
    // For rep analysis, we're more permissive but still want reasonable confidence
    return fault.confidence >= 0.7;
  }
  
  bool _meetsRealTimeThresholds(FeedbackResult fault) {
    switch (fault.severity) {
      case SeverityLevel.critical:
        return fault.confidence >= _criticalConfidenceThreshold;
      case SeverityLevel.major:
        return fault.confidence >= _majorConfidenceThreshold;
      case SeverityLevel.minor:
        // Minor faults are typically not given real-time feedback
        return false;
    }
  }
  
  bool _isWithinSuppressionCooldown(FaultType faultType, DateTime currentTime, Duration cooldown) {
    final lastFeedback = _lastFeedbackTime[faultType];
    if (lastFeedback == null) return false;
    
    return currentTime.difference(lastFeedback) < cooldown;
  }
  
  bool _exceedsRateLimit(DateTime currentTime, int maxPerMinute) {
    // Remove feedbacks older than 1 minute
    _allRecentFeedbacks.removeWhere(
      (time) => currentTime.difference(time) > const Duration(minutes: 1),
    );
    
    return _allRecentFeedbacks.length >= maxPerMinute;
  }
  
  bool _hasPersistedLongEnough(FeedbackResult fault, Duration persistenceWindow) {
    // This is a simplified implementation
    // In a real system, you'd track when the fault was first detected
    // and ensure it persists for the required duration
    
    // For now, we'll assume the fault has persisted if it's being reported
    // In practice, you'd maintain a sliding window of fault detections
    return true;
  }
  
  bool _hasConflictingFeedback(FeedbackResult fault) {
    // Check for conflicting feedback types
    final conflictingTypes = _getConflictingFaultTypes(fault.faultType);
    
    for (final conflictingType in conflictingTypes) {
      final lastFeedback = _lastFeedbackTime[conflictingType];
      if (lastFeedback != null) {
        final timeSinceConflict = DateTime.now().difference(lastFeedback);
        if (timeSinceConflict < const Duration(seconds: 5)) {
          return true;
        }
      }
    }
    
    return false;
  }
  
  List<FaultType> _getConflictingFaultTypes(FaultType faultType) {
    // Define conflicting fault types that shouldn't be reported simultaneously
    switch (faultType) {
      case FaultType.kneeValgus:
        return [FaultType.kneeVarus];
      case FaultType.kneeVarus:
        return [FaultType.kneeValgus];
      case FaultType.squatShallow:
        return [FaultType.noseOverToes]; // If squat is shallow, don't report forward lean
      case FaultType.noseOverToes:
        return [FaultType.squatShallow];
      case FaultType.backSagging:
        return [FaultType.plankSagging];
      case FaultType.plankSagging:
        return [FaultType.backSagging];
      default:
        return [];
    }
  }
  
  void _updateFeedbackTracking(FeedbackResult feedback, DateTime currentTime) {
    // Update last feedback time
    _lastFeedbackTime[feedback.faultType] = currentTime;
    
    // Update recent feedbacks tracking
    _recentFeedbacks.putIfAbsent(feedback.faultType, () => []).add(currentTime);
    
    // Update global recent feedbacks
    _allRecentFeedbacks.add(currentTime);
    
    // Clean up old tracking data
    _cleanupOldTrackingData(currentTime);
  }
  
  void _cleanupOldTrackingData(DateTime currentTime) {
    // Clean up recent feedbacks older than 5 minutes
    final cutoffTime = currentTime.subtract(const Duration(minutes: 5));
    
    for (final faultType in _recentFeedbacks.keys) {
      _recentFeedbacks[faultType]!.removeWhere((time) => time.isBefore(cutoffTime));
      
      if (_recentFeedbacks[faultType]!.isEmpty) {
        _recentFeedbacks.remove(faultType);
      }
    }
    
    // Clean up last feedback times for fault types with no recent feedbacks
    _lastFeedbackTime.removeWhere((faultType, lastTime) {
      return !_recentFeedbacks.containsKey(faultType) && 
             lastTime.isBefore(cutoffTime);
    });
  }
  
  /// Get feedback statistics for monitoring
  Map<String, dynamic> getFeedbackStatistics() {
    final now = DateTime.now();
    final lastMinute = now.subtract(const Duration(minutes: 1));
    
    final recentFeedbacks = _allRecentFeedbacks
        .where((time) => time.isAfter(lastMinute))
        .length;
    
    final activeFaults = _recentFeedbacks.keys.length;
    
    return {
      'recent_feedbacks_per_minute': recentFeedbacks,
      'active_fault_types': activeFaults,
      'last_feedback_times': Map.from(_lastFeedbackTime),
      'suppressed_faults': _getSuppressedFaults(now),
    };
  }
  
  List<FaultType> _getSuppressedFaults(DateTime currentTime) {
    final suppressed = <FaultType>[];
    
    for (final entry in _lastFeedbackTime.entries) {
      final faultType = entry.key;
      final lastTime = entry.value;
      
      // Check if this fault type is currently suppressed
      final settings = _exerciseSettings.values.first; // Use default settings
      if (currentTime.difference(lastTime) < settings.cooldown) {
        suppressed.add(faultType);
      }
    }
    
    return suppressed;
  }
  
  /// Reset feedback controller state (useful for new sessions)
  void reset() {
    _lastFeedbackTime.clear();
    _recentFeedbacks.clear();
    _allRecentFeedbacks.clear();
  }
  
  /// Update user preferences for feedback aggressiveness
  void updateFeedbackSettings(ExerciseType exerciseType, ExerciseFeedbackSettings settings) {
    _exerciseSettings[exerciseType] = settings;
  }
}

class ExerciseFeedbackSettings {
  final Duration cooldown;
  final int maxCorrectionsPerMinute;
  final Duration persistenceWindow;
  
  const ExerciseFeedbackSettings({
    required this.cooldown,
    required this.maxCorrectionsPerMinute,
    required this.persistenceWindow,
  });
  
  factory ExerciseFeedbackSettings.conservative() {
    return const ExerciseFeedbackSettings(
      cooldown: Duration(seconds: 20),
      maxCorrectionsPerMinute: 1,
      persistenceWindow: Duration(milliseconds: 1000),
    );
  }
  
  factory ExerciseFeedbackSettings.moderate() {
    return const ExerciseFeedbackSettings(
      cooldown: Duration(seconds: 12),
      maxCorrectionsPerMinute: 2,
      persistenceWindow: Duration(milliseconds: 600),
    );
  }
  
  factory ExerciseFeedbackSettings.aggressive() {
    return const ExerciseFeedbackSettings(
      cooldown: Duration(seconds: 8),
      maxCorrectionsPerMinute: 3,
      persistenceWindow: Duration(milliseconds: 400),
    );
  }
}