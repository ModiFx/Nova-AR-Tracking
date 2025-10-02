import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/services.dart';
import '../models/feedback_result.dart';

class AudioFeedbackService {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final FlutterTts _flutterTts = FlutterTts();
  
  bool _isInitialized = false;
  bool _audioEnabled = true;
  bool _ttsEnabled = true;
  bool _vibrationEnabled = true;
  
  // Pre-recorded audio cues for common feedback
  final Map<String, String> _audioCues = {
    'go_deeper': 'assets/sounds/go_deeper.mp3',
    'knees_out': 'assets/sounds/knees_out.mp3',
    'chest_up': 'assets/sounds/chest_up.mp3',
    'sit_back': 'assets/sounds/sit_back.mp3',
    'weight_on_heels': 'assets/sounds/weight_on_heels.mp3',
    'go_lower': 'assets/sounds/go_lower.mp3',
    'core_tight': 'assets/sounds/core_tight.mp3',
    'hips_up': 'assets/sounds/hips_up.mp3',
    'straight_line': 'assets/sounds/straight_line.mp3',
    'hinge_more': 'assets/sounds/hinge_more.mp3',
    'check_form': 'assets/sounds/check_form.mp3',
  };
  
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    try {
      // Initialize TTS
      await _flutterTts.setLanguage('en-US');
      await _flutterTts.setSpeechRate(0.8); // Slightly slower for clarity
      await _flutterTts.setVolume(0.8);
      await _flutterTts.setPitch(1.0);
      
      // Set up TTS completion handler
      _flutterTts.setCompletionHandler(() {
        // Audio feedback completed
      });
      
      // Set up TTS error handler
      _flutterTts.setErrorHandler((msg) {
        print('TTS Error: $msg');
      });
      
      _isInitialized = true;
    } catch (e) {
      print('Error initializing audio feedback service: $e');
      rethrow;
    }
  }
  
  /// Provide audio feedback for a detected fault
  Future<void> provideFeedback(FeedbackResult feedback) async {
    if (!_isInitialized || !_audioEnabled) return;
    
    try {
      // Get the appropriate audio message
      final audioMessage = feedback.audioMessage;
      
      // Try to play pre-recorded audio first, fall back to TTS
      final playedPreRecorded = await _playPreRecordedAudio(audioMessage);
      
      if (!playedPreRecorded && _ttsEnabled) {
        await _playTTS(audioMessage);
      }
      
      // Provide vibration feedback if enabled
      if (_vibrationEnabled) {
        await _provideVibrationFeedback(feedback.severity);
      }
    } catch (e) {
      print('Error providing audio feedback: $e');
    }
  }
  
  /// Play pre-recorded audio cue
  Future<bool> _playPreRecordedAudio(String message) async {
    final audioKey = _getAudioKey(message);
    final audioPath = _audioCues[audioKey];
    
    if (audioPath == null) return false;
    
    try {
      await _audioPlayer.play(AssetSource(audioPath.replaceFirst('assets/', '')));
      return true;
    } catch (e) {
      print('Error playing pre-recorded audio: $e');
      return false;
    }
  }
  
  /// Play TTS audio
  Future<void> _playTTS(String message) async {
    try {
      await _flutterTts.speak(message);
    } catch (e) {
      print('Error playing TTS: $e');
    }
  }
  
  /// Provide vibration feedback based on severity
  Future<void> _provideVibrationFeedback(SeverityLevel severity) async {
    try {
      switch (severity) {
        case SeverityLevel.critical:
          // Strong vibration for critical faults
          await HapticFeedback.heavyImpact();
          break;
        case SeverityLevel.major:
          // Medium vibration for major faults
          await HapticFeedback.mediumImpact();
          break;
        case SeverityLevel.minor:
          // Light vibration for minor faults
          await HapticFeedback.lightImpact();
          break;
      }
    } catch (e) {
      print('Error providing vibration feedback: $e');
    }
  }
  
  /// Map audio message to audio key
  String _getAudioKey(String message) {
    switch (message.toLowerCase()) {
      case 'go deeper':
        return 'go_deeper';
      case 'knees out':
        return 'knees_out';
      case 'chest up':
        return 'chest_up';
      case 'sit back':
        return 'sit_back';
      case 'weight on heels':
        return 'weight_on_heels';
      case 'go lower':
        return 'go_lower';
      case 'core tight':
        return 'core_tight';
      case 'hips up':
        return 'hips_up';
      case 'straight line':
        return 'straight_line';
      case 'hinge more':
        return 'hinge_more';
      case 'check form':
        return 'check_form';
      default:
        return 'check_form'; // Default fallback
    }
  }
  
  /// Play a custom audio message
  Future<void> playCustomMessage(String message) async {
    if (!_isInitialized || !_ttsEnabled) return;
    
    await _playTTS(message);
  }
  
  /// Play a pre-recorded cue by key
  Future<void> playCue(String cueKey) async {
    if (!_isInitialized || !_audioEnabled) return;
    
    await _playPreRecordedAudio(cueKey);
  }
  
  /// Stop current audio feedback
  Future<void> stopFeedback() async {
    try {
      await _audioPlayer.stop();
      await _flutterTts.stop();
    } catch (e) {
      print('Error stopping audio feedback: $e');
    }
  }
  
  /// Set audio settings
  void setAudioEnabled(bool enabled) {
    _audioEnabled = enabled;
  }
  
  void setTTSEnabled(bool enabled) {
    _ttsEnabled = enabled;
  }
  
  void setVibrationEnabled(bool enabled) {
    _vibrationEnabled = enabled;
  }
  
  /// Set TTS settings
  Future<void> setTTSSettings({
    String? language,
    double? speechRate,
    double? volume,
    double? pitch,
  }) async {
    if (language != null) await _flutterTts.setLanguage(language);
    if (speechRate != null) await _flutterTts.setSpeechRate(speechRate);
    if (volume != null) await _flutterTts.setVolume(volume);
    if (pitch != null) await _flutterTts.setPitch(pitch);
  }
  
  /// Get current settings
  Map<String, dynamic> getSettings() {
    return {
      'audio_enabled': _audioEnabled,
      'tts_enabled': _ttsEnabled,
      'vibration_enabled': _vibrationEnabled,
      'is_initialized': _isInitialized,
    };
  }
  
  /// Dispose resources
  void dispose() {
    _audioPlayer.dispose();
    _flutterTts.stop();
  }
}