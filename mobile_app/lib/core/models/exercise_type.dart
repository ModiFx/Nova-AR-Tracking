enum ExerciseType {
  squat,
  hipHinge,
  pushup,
  plank,
  gluteBridge,
  deadBug,
  shoulderRotation;

  String get displayName {
    switch (this) {
      case ExerciseType.squat:
        return 'Bodyweight Squat';
      case ExerciseType.hipHinge:
        return 'Hip Hinge';
      case ExerciseType.pushup:
        return 'Push-up';
      case ExerciseType.plank:
        return 'Plank';
      case ExerciseType.gluteBridge:
        return 'Glute Bridge';
      case ExerciseType.deadBug:
        return 'Dead Bug';
      case ExerciseType.shoulderRotation:
        return 'Shoulder Rotation';
    }
  }

  String get description {
    switch (this) {
      case ExerciseType.squat:
        return 'Lower body strength exercise focusing on proper knee and hip mechanics';
      case ExerciseType.hipHinge:
        return 'Hip-dominant movement pattern for posterior chain strengthening';
      case ExerciseType.pushup:
        return 'Upper body pushing exercise emphasizing core stability';
      case ExerciseType.plank:
        return 'Isometric core exercise maintaining neutral spine alignment';
      case ExerciseType.gluteBridge:
        return 'Hip extension exercise targeting glutes and hamstrings';
      case ExerciseType.deadBug:
        return 'Core stability exercise with coordinated limb movements';
      case ExerciseType.shoulderRotation:
        return 'Shoulder mobility and stability exercise';
    }
  }

  List<String> get recommendedCameraPresets {
    switch (this) {
      case ExerciseType.squat:
        return ['side', 'front'];
      case ExerciseType.hipHinge:
        return ['side', 'front'];
      case ExerciseType.pushup:
        return ['side'];
      case ExerciseType.plank:
        return ['side'];
      case ExerciseType.gluteBridge:
        return ['side'];
      case ExerciseType.deadBug:
        return ['front'];
      case ExerciseType.shoulderRotation:
        return ['front', 'side'];
    }
  }

  String get defaultCameraPreset {
    return recommendedCameraPresets.first;
  }

  Duration get defaultRepDuration {
    switch (this) {
      case ExerciseType.squat:
        return const Duration(seconds: 3);
      case ExerciseType.hipHinge:
        return const Duration(seconds: 3);
      case ExerciseType.pushup:
        return const Duration(seconds: 4);
      case ExerciseType.plank:
        return const Duration(seconds: 30);
      case ExerciseType.gluteBridge:
        return const Duration(seconds: 3);
      case ExerciseType.deadBug:
        return const Duration(seconds: 4);
      case ExerciseType.shoulderRotation:
        return const Duration(seconds: 2);
    }
  }
}