import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../services/pose_detection_service.dart';
import '../../features/camera/camera_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/session/session_screen.dart';

class NovaARApp extends ConsumerWidget {
  const NovaARApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Nova AR Tracking',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        fontFamily: 'Inter',
        useMaterial3: true,
      ),
      home: const AppInitializer(),
      routes: {
        '/onboarding': (context) => const OnboardingScreen(),
        '/camera': (context) => const CameraScreen(),
        '/session': (context) => const SessionScreen(),
      },
    );
  }
}

class AppInitializer extends ConsumerStatefulWidget {
  const AppInitializer({super.key});

  @override
  ConsumerState<AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends ConsumerState<AppInitializer> {
  bool _isInitialized = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      // Initialize pose detection service
      final poseService = ref.read(poseDetectionServiceProvider);
      await poseService.initialize();
      
      setState(() {
        _isInitialized = true;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
    }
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
              Text('Initialization Error: $_error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _error = null;
                    _isInitialized = false;
                  });
                  _initializeApp();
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
              Text('Initializing Nova AR Tracking...'),
            ],
          ),
        ),
      );
    }

    // Check if user has completed onboarding
    final hasCompletedOnboarding = AppConfig.hasCompletedOnboarding();
    
    if (!hasCompletedOnboarding) {
      return const OnboardingScreen();
    }

    return const CameraScreen();
  }
}