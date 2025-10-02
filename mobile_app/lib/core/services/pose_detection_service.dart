import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import '../models/pose_keypoint.dart';
import '../models/pose_result.dart';

class PoseDetectionService {
  Interpreter? _interpreter;
  bool _isInitialized = false;
  
  // Model configuration
  static const String _modelPath = 'assets/models/movenet_lightning.tflite';
  static const int _inputSize = 192; // MoveNet Lightning input size
  static const int _numKeypoints = 17;
  
  Future<void> initialize() async {
    try {
      // Load the TFLite model
      _interpreter = await Interpreter.fromAsset(_modelPath);
      _isInitialized = true;
      
      if (kDebugMode) {
        print('Pose detection model loaded successfully');
        print('Input shape: ${_interpreter!.getInputTensor(0).shape}');
        print('Output shape: ${_interpreter!.getOutputTensor(0).shape}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error loading pose detection model: $e');
      }
      rethrow;
    }
  }
  
  Future<PoseResult?> detectPose(List<List<int>> imageData) async {
    if (!_isInitialized || _interpreter == null) {
      throw Exception('Pose detection service not initialized');
    }
    
    try {
      // Preprocess image data
      final input = _preprocessImage(imageData);
      
      // Run inference
      final output = List.filled(1 * _numKeypoints * 3, 0.0).reshape([1, _numKeypoints, 3]);
      _interpreter!.run(input, output);
      
      // Postprocess results
      final keypoints = _postprocessOutput(output[0]);
      
      return PoseResult(
        keypoints: keypoints,
        confidence: _calculateOverallConfidence(keypoints),
        timestamp: DateTime.now(),
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error during pose detection: $e');
      }
      return null;
    }
  }
  
  List<List<double>> _preprocessImage(List<List<int>> imageData) {
    // Convert image data to normalized float array
    // This is a simplified implementation - actual preprocessing
    // would depend on your specific image format and requirements
    final input = List.generate(
      1 * _inputSize * _inputSize * 3,
      (index) => 0.0,
    ).reshape([1, _inputSize, _inputSize, 3]);
    
    // Normalize pixel values to [-1, 1] range
    for (int i = 0; i < _inputSize; i++) {
      for (int j = 0; j < _inputSize; j++) {
        for (int k = 0; k < 3; k++) {
          input[0][i][j][k] = (imageData[i][j] / 255.0) * 2.0 - 1.0;
        }
      }
    }
    
    return input;
  }
  
  List<PoseKeypoint> _postprocessOutput(List<List<double>> output) {
    final keypoints = <PoseKeypoint>[];
    
    for (int i = 0; i < _numKeypoints; i++) {
      final x = output[i][0];
      final y = output[i][1];
      final confidence = output[i][2];
      
      keypoints.add(PoseKeypoint(
        id: i,
        x: x,
        y: y,
        confidence: confidence,
        name: _getKeypointName(i),
      ));
    }
    
    return keypoints;
  }
  
  String _getKeypointName(int id) {
    const keypointNames = [
      'nose',
      'left_eye',
      'right_eye',
      'left_ear',
      'right_ear',
      'left_shoulder',
      'right_shoulder',
      'left_elbow',
      'right_elbow',
      'left_wrist',
      'right_wrist',
      'left_hip',
      'right_hip',
      'left_knee',
      'right_knee',
      'left_ankle',
      'right_ankle',
    ];
    
    return keypointNames[id];
  }
  
  double _calculateOverallConfidence(List<PoseKeypoint> keypoints) {
    if (keypoints.isEmpty) return 0.0;
    
    final totalConfidence = keypoints
        .map((kp) => kp.confidence)
        .reduce((a, b) => a + b);
    
    return totalConfidence / keypoints.length;
  }
  
  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _isInitialized = false;
  }
}

// Provider for dependency injection
final poseDetectionServiceProvider = Provider<PoseDetectionService>((ref) {
  return PoseDetectionService();
});