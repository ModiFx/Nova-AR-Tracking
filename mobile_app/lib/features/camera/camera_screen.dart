import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/models/pose_result.dart';
import '../../core/models/exercise_type.dart';
import '../../core/services/pose_detection_service.dart';
import '../../core/services/pose_preprocessing_service.dart';
import '../../core/services/exercise_heuristics.dart';
import '../../core/services/feedback_controller.dart';
import '../../core/services/audio_feedback_service.dart';
import '../session/session_screen.dart';

class CameraScreen extends ConsumerStatefulWidget {
  const CameraScreen({super.key});

  @override
  ConsumerState<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends ConsumerState<CameraScreen> {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isInitialized = false;
  bool _isProcessing = false;
  String? _error;
  
  // Exercise tracking
  ExerciseType? _selectedExercise;
  bool _isSessionActive = false;
  
  // Pose detection
  final PoseDetectionService _poseDetectionService = PoseDetectionService();
  final PosePreprocessingService _preprocessingService = PosePreprocessingService();
  final ExerciseHeuristics _heuristics = ExerciseHeuristics();
  final FeedbackController _feedbackController = FeedbackController();
  final AudioFeedbackService _audioService = AudioFeedbackService();
  
  // Pose overlay
  PoseResult? _currentPose;
  List<FeedbackResult> _activeFeedbacks = [];
  
  // Processing state
  Timer? _processingTimer;
  final List<PoseResult> _poseHistory = [];
  
  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _initializeServices();
  }
  
  @override
  void dispose() {
    _cameraController?.dispose();
    _processingTimer?.cancel();
    _poseDetectionService.dispose();
    _preprocessingService.dispose();
    _audioService.dispose();
    super.dispose();
  }
  
  Future<void> _initializeCamera() async {
    try {
      // Request camera permission
      final status = await Permission.camera.request();
      if (status != PermissionStatus.granted) {
        setState(() {
          _error = 'Camera permission denied';
        });
        return;
      }
      
      // Get available cameras
      _cameras = await availableCameras();
      if (_cameras == null || _cameras!.isEmpty) {
        setState(() {
          _error = 'No cameras available';
        });
        return;
      }
      
      // Initialize camera controller
      _cameraController = CameraController(
        _cameras!.first,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      
      await _cameraController!.initialize();
      
      setState(() {
        _isInitialized = true;
      });
    } catch (e) {
      setState(() {
        _error = 'Camera initialization failed: $e';
      });
    }
  }
  
  Future<void> _initializeServices() async {
    try {
      await _poseDetectionService.initialize();
      await _audioService.initialize();
    } catch (e) {
      setState(() {
        _error = 'Service initialization failed: $e';
      });
    }
  }
  
  void _startSession(ExerciseType exerciseType) {
    setState(() {
      _selectedExercise = exerciseType;
      _isSessionActive = true;
      _activeFeedbacks.clear();
      _poseHistory.clear();
    });
    
    // Start processing timer
    _processingTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      _processFrame();
    });
  }
  
  void _stopSession() {
    setState(() {
      _isSessionActive = false;
      _selectedExercise = null;
    });
    
    _processingTimer?.cancel();
    
    // Navigate to session results
    if (_selectedExercise != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SessionScreen(
            exerciseType: _selectedExercise!,
            poseHistory: List.from(_poseHistory),
            feedbackHistory: List.from(_activeFeedbacks),
          ),
        ),
      );
    }
  }
  
  Future<void> _processFrame() async {
    if (!_isInitialized || _cameraController == null || _isProcessing || !_isSessionActive) {
      return;
    }
    
    setState(() {
      _isProcessing = true;
    });
    
    try {
      // Capture frame
      final image = await _cameraController!.takePicture();
      
      // Convert to format suitable for pose detection
      final imageData = await _convertImageToData(image.path);
      
      // Detect pose
      final poseResult = await _poseDetectionService.detectPose(imageData);
      
      if (poseResult != null) {
        // Preprocess pose
        final processedPose = _preprocessingService.processPose(poseResult);
        
        // Analyze for faults
        if (_selectedExercise != null) {
          final detectedFaults = _heuristics.analyzePose(
            processedPose,
            _selectedExercise!,
            {}, // Calibration data would go here
          );
          
          // Process through feedback controller
          final eligibleFeedbacks = _feedbackController.processPoseAnalysis(
            detectedFaults,
            _selectedExercise!,
            DateTime.now(),
          );
          
          // Provide audio feedback
          for (final feedback in eligibleFeedbacks) {
            await _audioService.provideFeedback(feedback);
          }
          
          setState(() {
            _currentPose = processedPose;
            _activeFeedbacks = eligibleFeedbacks;
            _poseHistory.add(processedPose);
          });
        }
      }
    } catch (e) {
      print('Error processing frame: $e');
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }
  
  Future<List<List<int>>> _convertImageToData(String imagePath) async {
    // This is a simplified implementation
    // In practice, you'd need to properly convert the image to the format
    // expected by your pose detection model
    final file = File(imagePath);
    final bytes = await file.readAsBytes();
    
    // Convert bytes to 2D array format
    // This is a placeholder - actual implementation would depend on your model requirements
    final List<List<int>> imageData = [];
    for (int i = 0; i < 192; i++) { // Assuming 192x192 input
      final row = <int>[];
      for (int j = 0; j < 192; j++) {
        final pixelIndex = (i * 192 + j) * 3; // RGB
        row.add(pixelIndex < bytes.length ? bytes[pixelIndex] : 0);
      }
      imageData.add(row);
    }
    
    return imageData;
  }
  
  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(_error!),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _error = null;
                  });
                  _initializeCamera();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    
    if (!_isInitialized) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Initializing Camera...'),
            ],
          ),
        ),
      );
    }
    
    return Scaffold(
      body: Stack(
        children: [
          // Camera preview
          Positioned.fill(
            child: CameraPreview(_cameraController!),
          ),
          
          // Pose overlay
          if (_currentPose != null)
            Positioned.fill(
              child: CustomPaint(
                painter: PoseOverlayPainter(
                  pose: _currentPose!,
                  activeFeedbacks: _activeFeedbacks,
                ),
              ),
            ),
          
          // Top controls
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Exercise selection
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _selectedExercise?.displayName ?? 'Select Exercise',
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
                
                // Session controls
                Row(
                  children: [
                    if (!_isSessionActive)
                      ElevatedButton(
                        onPressed: _selectedExercise != null ? () => _startSession(_selectedExercise!) : null,
                        child: const Text('Start'),
                      )
                    else
                      ElevatedButton(
                        onPressed: _stopSession,
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        child: const Text('Stop'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          
          // Bottom controls
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 16,
            left: 16,
            right: 16,
            child: Column(
              children: [
                // Exercise selection buttons
                if (!_isSessionActive)
                  Container(
                    height: 60,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: ExerciseType.values.length,
                      itemBuilder: (context, index) {
                        final exercise = ExerciseType.values[index];
                        final isSelected = _selectedExercise == exercise;
                        
                        return Container(
                          margin: const EdgeInsets.only(right: 8),
                          child: ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _selectedExercise = exercise;
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isSelected ? Colors.blue : Colors.grey,
                            ),
                            child: Text(exercise.displayName),
                          ),
                        );
                      },
                    ),
                  ),
                
                // Feedback display
                if (_isSessionActive && _activeFeedbacks.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: _activeFeedbacks.map((feedback) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            feedback.audioMessage,
                            style: TextStyle(
                              color: _getSeverityColor(feedback.severity),
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Color _getSeverityColor(SeverityLevel severity) {
    switch (severity) {
      case SeverityLevel.critical:
        return Colors.red;
      case SeverityLevel.major:
        return Colors.orange;
      case SeverityLevel.minor:
        return Colors.yellow;
    }
  }
}

class PoseOverlayPainter extends CustomPainter {
  final PoseResult pose;
  final List<FeedbackResult> activeFeedbacks;
  
  PoseOverlayPainter({
    required this.pose,
    required this.activeFeedbacks,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.cyan
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;
    
    // Draw pose keypoints
    for (final keypoint in pose.keypoints) {
      if (keypoint.confidence > 0.3) {
        final x = keypoint.x * size.width;
        final y = keypoint.y * size.height;
        
        canvas.drawCircle(
          Offset(x, y),
          4.0,
          paint..color = _getKeypointColor(keypoint.confidence),
        );
      }
    }
    
    // Draw pose connections
    _drawPoseConnections(canvas, size, paint);
    
    // Highlight keypoints with active feedback
    _highlightFeedbackKeypoints(canvas, size);
  }
  
  void _drawPoseConnections(Canvas canvas, Size size, Paint paint) {
    // Define pose connections (simplified)
    final connections = [
      ['left_shoulder', 'right_shoulder'],
      ['left_shoulder', 'left_elbow'],
      ['left_elbow', 'left_wrist'],
      ['right_shoulder', 'right_elbow'],
      ['right_elbow', 'right_wrist'],
      ['left_shoulder', 'left_hip'],
      ['right_shoulder', 'right_hip'],
      ['left_hip', 'right_hip'],
      ['left_hip', 'left_knee'],
      ['left_knee', 'left_ankle'],
      ['right_hip', 'right_knee'],
      ['right_knee', 'right_ankle'],
    ];
    
    for (final connection in connections) {
      final kp1 = pose.getKeypointByName(connection[0]);
      final kp2 = pose.getKeypointByName(connection[1]);
      
      if (kp1 != null && kp2 != null && 
          kp1.confidence > 0.3 && kp2.confidence > 0.3) {
        final start = Offset(kp1.x * size.width, kp1.y * size.height);
        final end = Offset(kp2.x * size.width, kp2.y * size.height);
        
        canvas.drawLine(start, end, paint);
      }
    }
  }
  
  void _highlightFeedbackKeypoints(Canvas canvas, Size size) {
    // Highlight keypoints related to active feedback
    for (final feedback in activeFeedbacks) {
      final color = _getFeedbackColor(feedback.severity);
      final paint = Paint()
        ..color = color
        ..strokeWidth = 6.0
        ..style = PaintingStyle.stroke;
      
      // Highlight relevant keypoints based on fault type
      final keypointsToHighlight = _getKeypointsForFault(feedback.faultType);
      
      for (final keypointName in keypointsToHighlight) {
        final keypoint = pose.getKeypointByName(keypointName);
        if (keypoint != null && keypoint.confidence > 0.3) {
          final x = keypoint.x * size.width;
          final y = keypoint.y * size.height;
          
          canvas.drawCircle(Offset(x, y), 8.0, paint);
        }
      }
    }
  }
  
  Color _getKeypointColor(double confidence) {
    if (confidence > 0.8) return Colors.green;
    if (confidence > 0.5) return Colors.yellow;
    return Colors.red;
  }
  
  Color _getFeedbackColor(SeverityLevel severity) {
    switch (severity) {
      case SeverityLevel.critical:
        return Colors.red;
      case SeverityLevel.major:
        return Colors.orange;
      case SeverityLevel.minor:
        return Colors.yellow;
    }
  }
  
  List<String> _getKeypointsForFault(FaultType faultType) {
    switch (faultType) {
      case FaultType.kneeValgus:
      case FaultType.kneeVarus:
        return ['left_knee', 'right_knee', 'left_ankle', 'right_ankle'];
      case FaultType.backRounding:
      case FaultType.backRoundingHinge:
        return ['left_shoulder', 'right_shoulder', 'left_hip', 'right_hip'];
      case FaultType.squatShallow:
        return ['left_hip', 'right_hip', 'left_knee', 'right_knee'];
      case FaultType.pushupIncomplete:
        return ['left_elbow', 'right_elbow', 'left_shoulder', 'right_shoulder'];
      case FaultType.plankSagging:
        return ['left_hip', 'right_hip', 'left_shoulder', 'right_shoulder'];
      default:
        return [];
    }
  }
  
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}