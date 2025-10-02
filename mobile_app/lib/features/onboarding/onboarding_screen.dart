import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/models/exercise_type.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  
  // User preferences
  String _selectedExercise = ExerciseType.squat.name;
  String _selectedCameraPreset = 'side';
  bool _audioEnabled = true;
  bool _vibrationEnabled = true;
  bool _cloudAnalysisConsent = false;
  
  final List<OnboardingPage> _pages = [
    OnboardingPage(
      title: 'Welcome to Nova AR Tracking',
      subtitle: 'Get real-time feedback on your exercise form',
      description: 'Our AI-powered system analyzes your movements and provides actionable corrections to help you exercise safely and effectively.',
      image: Icons.fitness_center,
    ),
    OnboardingPage(
      title: 'Choose Your Exercise',
      subtitle: 'Select the exercise you want to practice',
      description: 'We support various bodyweight exercises with specialized form analysis for each movement pattern.',
      image: Icons.list_alt,
    ),
    OnboardingPage(
      title: 'Camera Setup',
      subtitle: 'Position your camera for optimal tracking',
      description: 'Place your device so your full body is visible. We\'ll help you find the best angle for accurate pose detection.',
      image: Icons.camera_alt,
    ),
    OnboardingPage(
      title: 'Calibration',
      subtitle: 'Let\'s calibrate the system for your body',
      description: 'Stand in a T-pose for a few seconds so we can learn your proportions and optimize the analysis.',
      image: Icons.tune,
    ),
    OnboardingPage(
      title: 'Preferences',
      subtitle: 'Customize your experience',
      description: 'Set your preferences for audio feedback, vibrations, and optional cloud analysis for improved accuracy.',
      image: Icons.settings,
    ),
  ];
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Progress indicator
            Container(
              padding: const EdgeInsets.all(16),
              child: LinearProgressIndicator(
                value: (_currentPage + 1) / _pages.length,
                backgroundColor: Colors.grey[300],
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
              ),
            ),
            
            // Page content
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                  });
                },
                itemCount: _pages.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        // Page content
                        Expanded(
                          child: _buildPageContent(index),
                        ),
                        
                        // Navigation buttons
                        _buildNavigationButtons(),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildPageContent(int index) {
    final page = _pages[index];
    
    return Column(
      children: [
        // Icon
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            page.image,
            size: 60,
            color: Colors.blue,
          ),
        ),
        
        const SizedBox(height: 32),
        
        // Title
        Text(
          page.title,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        
        const SizedBox(height: 8),
        
        // Subtitle
        Text(
          page.subtitle,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: Colors.grey[600],
          ),
          textAlign: TextAlign.center,
        ),
        
        const SizedBox(height: 24),
        
        // Description
        Text(
          page.description,
          style: Theme.of(context).textTheme.bodyLarge,
          textAlign: TextAlign.center,
        ),
        
        const SizedBox(height: 32),
        
        // Page-specific content
        Expanded(
          child: _buildPageSpecificContent(index),
        ),
      ],
    );
  }
  
  Widget _buildPageSpecificContent(int index) {
    switch (index) {
      case 1:
        return _buildExerciseSelection();
      case 2:
        return _buildCameraSetup();
      case 3:
        return _buildCalibration();
      case 4:
        return _buildPreferences();
      default:
        return const SizedBox.shrink();
    }
  }
  
  Widget _buildExerciseSelection() {
    return Column(
      children: [
        Text(
          'Select your primary exercise:',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 16),
        ...ExerciseType.values.map((exercise) {
          final isSelected = _selectedExercise == exercise.name;
          
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Radio<String>(
                value: exercise.name,
                groupValue: _selectedExercise,
                onChanged: (value) {
                  setState(() {
                    _selectedExercise = value!;
                  });
                },
              ),
              title: Text(exercise.displayName),
              subtitle: Text(exercise.description),
              tileColor: isSelected ? Colors.blue.withOpacity(0.1) : null,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(
                  color: isSelected ? Colors.blue : Colors.grey[300]!,
                  width: isSelected ? 2 : 1,
                ),
              ),
              onTap: () {
                setState(() {
                  _selectedExercise = exercise.name;
                });
              },
            ),
          );
        }).toList(),
      ],
    );
  }
  
  Widget _buildCameraSetup() {
    final selectedExercise = ExerciseType.values.firstWhere(
      (e) => e.name == _selectedExercise,
    );
    
    return Column(
      children: [
        Text(
          'Recommended camera position for ${selectedExercise.displayName}:',
          style: Theme.of(context).textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.blue.withOpacity(0.3)),
          ),
          child: Column(
            children: [
              Icon(
                _getCameraPresetIcon(selectedExercise.defaultCameraPreset),
                size: 48,
                color: Colors.blue,
              ),
              const SizedBox(height: 8),
              Text(
                '${selectedExercise.defaultCameraPreset.toUpperCase()} VIEW',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _getCameraPresetDescription(selectedExercise.defaultCameraPreset),
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[600]),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Alternative positions:',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: selectedExercise.recommendedCameraPresets.map((preset) {
            final isSelected = _selectedCameraPreset == preset;
            
            return FilterChip(
              label: Text(preset.toUpperCase()),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _selectedCameraPreset = preset;
                });
              },
            );
          }).toList(),
        ),
      ],
    );
  }
  
  Widget _buildCalibration() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.orange.withOpacity(0.3)),
          ),
          child: Column(
            children: [
              const Icon(
                Icons.accessibility_new,
                size: 48,
                color: Colors.orange,
              ),
              const SizedBox(height: 16),
              const Text(
                'T-Pose Calibration',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Stand with your arms extended horizontally to create a T-shape. This helps us understand your body proportions.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _startCalibration,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start Calibration'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Calibration Tips:',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        const Text(
          '• Stand 6-8 feet from the camera\n'
          '• Ensure good lighting\n'
          '• Keep your full body visible\n'
          '• Hold the pose for 3 seconds',
          style: TextStyle(fontSize: 14),
        ),
      ],
    );
  }
  
  Widget _buildPreferences() {
    return Column(
      children: [
        SwitchListTile(
          title: const Text('Audio Feedback'),
          subtitle: const Text('Hear real-time form corrections'),
          value: _audioEnabled,
          onChanged: (value) {
            setState(() {
              _audioEnabled = value;
            });
          },
        ),
        SwitchListTile(
          title: const Text('Vibration Feedback'),
          subtitle: const Text('Feel haptic feedback for corrections'),
          value: _vibrationEnabled,
          onChanged: (value) {
            setState(() {
              _vibrationEnabled = value;
            });
          },
        ),
        SwitchListTile(
          title: const Text('Cloud Analysis'),
          subtitle: const Text('Upload anonymized data for improved accuracy (optional)'),
          value: _cloudAnalysisConsent,
          onChanged: (value) {
            setState(() {
              _cloudAnalysisConsent = value;
            });
          },
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'Cloud analysis helps us improve the system by analyzing anonymized movement patterns. No personal information is shared.',
            style: TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }
  
  Widget _buildNavigationButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Back button
        if (_currentPage > 0)
          TextButton(
            onPressed: () {
              _pageController.previousPage(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            },
            child: const Text('Back'),
          )
        else
          const SizedBox.shrink(),
        
        // Next/Finish button
        ElevatedButton(
          onPressed: _currentPage < _pages.length - 1 ? _nextPage : _finishOnboarding,
          child: Text(_currentPage < _pages.length - 1 ? 'Next' : 'Get Started'),
        ),
      ],
    );
  }
  
  void _nextPage() {
    _pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }
  
  Future<void> _startCalibration() async {
    // Show calibration dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Calibration'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Hold the T-pose for 3 seconds...'),
          ],
        ),
      ),
    );
    
    // Simulate calibration process
    await Future.delayed(const Duration(seconds: 3));
    
    // Close dialog
    if (mounted) {
      Navigator.of(context).pop();
      
      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Calibration completed successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }
  
  Future<void> _finishOnboarding() async {
    // Save user preferences
    await AppConfig.setUserPreferences({
      'selected_exercise': _selectedExercise,
      'camera_preset': _selectedCameraPreset,
      'audio_enabled': _audioEnabled,
      'vibration_enabled': _vibrationEnabled,
      'cloud_analysis_consent': _cloudAnalysisConsent,
    });
    
    // Save calibration data (simplified)
    await AppConfig.setCalibrationData({
      'exercise_type': _selectedExercise,
      'camera_preset': _selectedCameraPreset,
      'calibration_timestamp': DateTime.now().toIso8601String(),
    });
    
    // Mark onboarding as completed
    await AppConfig.setOnboardingCompleted();
    
    // Navigate to camera screen
    if (mounted) {
      Navigator.of(context).pushReplacementNamed('/camera');
    }
  }
  
  IconData _getCameraPresetIcon(String preset) {
    switch (preset) {
      case 'side':
        return Icons.view_side;
      case 'front':
        return Icons.view_front;
      case '45':
        return Icons.view_in_ar;
      default:
        return Icons.camera_alt;
    }
  }
  
  String _getCameraPresetDescription(String preset) {
    switch (preset) {
      case 'side':
        return 'Position your device to the side for lateral movement analysis';
      case 'front':
        return 'Position your device in front for frontal movement analysis';
      case '45':
        return 'Position your device at a 45-degree angle for comprehensive analysis';
      default:
        return 'Recommended camera position for this exercise';
    }
  }
}

class OnboardingPage {
  final String title;
  final String subtitle;
  final String description;
  final IconData image;
  
  const OnboardingPage({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.image,
  });
}