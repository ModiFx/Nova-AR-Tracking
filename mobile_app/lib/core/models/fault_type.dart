enum SeverityLevel {
  minor(1, 'Minor'),
  major(2, 'Major'),
  critical(3, 'Critical');

  const SeverityLevel(this.value, this.displayName);
  final int value;
  final String displayName;
}

enum FaultType {
  // Squat faults
  squatShallow,
  kneeValgus,
  kneeVarus,
  backRounding,
  noseOverToes,
  heelLift,
  asymmetricalSquat,

  // Hip hinge faults
  hipHingeInsufficient,
  backRoundingHinge,
  kneeFlexionExcessive,
  hipShift,

  // Pushup faults
  pushupIncomplete,
  backSagging,
  headDropping,
  handPosition,
  elbowFlare,

  // Plank faults
  plankSagging,
  plankRounding,
  headPosition,
  hipHeight,

  // Glute bridge faults
  bridgeIncomplete,
  hipDrop,
  kneeCollapse,

  // Dead bug faults
  deadBugRibFlare,
  deadBugHipShift,
  deadBugIncomplete,

  // Shoulder rotation faults
  shoulderRotationIncomplete,
  shoulderCompensation,
  shoulderRange;

  String get displayName {
    switch (this) {
      // Squat faults
      case FaultType.squatShallow:
        return 'Shallow Squat';
      case FaultType.kneeValgus:
        return 'Knee Valgus';
      case FaultType.kneeVarus:
        return 'Knee Varus';
      case FaultType.backRounding:
        return 'Back Rounding';
      case FaultType.noseOverToes:
        return 'Forward Lean';
      case FaultType.heelLift:
        return 'Heel Lift';
      case FaultType.asymmetricalSquat:
        return 'Asymmetrical Movement';

      // Hip hinge faults
      case FaultType.hipHingeInsufficient:
        return 'Insufficient Hip Hinge';
      case FaultType.backRoundingHinge:
        return 'Back Rounding';
      case FaultType.kneeFlexionExcessive:
        return 'Excessive Knee Flexion';
      case FaultType.hipShift:
        return 'Hip Shift';

      // Pushup faults
      case FaultType.pushupIncomplete:
        return 'Incomplete Range';
      case FaultType.backSagging:
        return 'Back Sagging';
      case FaultType.headDropping:
        return 'Head Dropping';
      case FaultType.handPosition:
        return 'Poor Hand Position';
      case FaultType.elbowFlare:
        return 'Elbow Flare';

      // Plank faults
      case FaultType.plankSagging:
        return 'Hip Sagging';
      case FaultType.plankRounding:
        return 'Back Rounding';
      case FaultType.headPosition:
        return 'Poor Head Position';
      case FaultType.hipHeight:
        return 'Incorrect Hip Height';

      // Glute bridge faults
      case FaultType.bridgeIncomplete:
        return 'Incomplete Bridge';
      case FaultType.hipDrop:
        return 'Hip Drop';
      case FaultType.kneeCollapse:
        return 'Knee Collapse';

      // Dead bug faults
      case FaultType.deadBugRibFlare:
        return 'Rib Flare';
      case FaultType.deadBugHipShift:
        return 'Hip Shift';
      case FaultType.deadBugIncomplete:
        return 'Incomplete Movement';

      // Shoulder rotation faults
      case FaultType.shoulderRotationIncomplete:
        return 'Incomplete Rotation';
      case FaultType.shoulderCompensation:
        return 'Compensation Pattern';
      case FaultType.shoulderRange:
        return 'Limited Range';
    }
  }

  String get description {
    switch (this) {
      // Squat faults
      case FaultType.squatShallow:
        return 'Hip crease does not descend below knee level';
      case FaultType.kneeValgus:
        return 'Knees collapse inward during descent';
      case FaultType.kneeVarus:
        return 'Knees bow outward during movement';
      case FaultType.backRounding:
        return 'Spine loses neutral alignment';
      case FaultType.noseOverToes:
        return 'Excessive forward lean beyond knees';
      case FaultType.heelLift:
        return 'Heels come off the ground';
      case FaultType.asymmetricalSquat:
        return 'Uneven movement pattern left to right';

      // Hip hinge faults
      case FaultType.hipHingeInsufficient:
        return 'Insufficient hip flexion for proper hinge pattern';
      case FaultType.backRoundingHinge:
        return 'Spine rounds during hinge movement';
      case FaultType.kneeFlexionExcessive:
        return 'Too much knee flexion, not enough hip flexion';
      case FaultType.hipShift:
        return 'Hips shift laterally during movement';

      // Pushup faults
      case FaultType.pushupIncomplete:
        return 'Chest does not reach proper depth';
      case FaultType.backSagging:
        return 'Lower back sags during movement';
      case FaultType.headDropping:
        return 'Head drops forward or down';
      case FaultType.handPosition:
        return 'Hands positioned too wide or narrow';
      case FaultType.elbowFlare:
        return 'Elbows flare out excessively';

      // Plank faults
      case FaultType.plankSagging:
        return 'Hips drop below neutral alignment';
      case FaultType.plankRounding:
        return 'Upper back rounds excessively';
      case FaultType.headPosition:
        return 'Head position is not neutral';
      case FaultType.hipHeight:
        return 'Hips positioned too high or low';

      // Glute bridge faults
      case FaultType.bridgeIncomplete:
        return 'Hips do not reach full extension';
      case FaultType.hipDrop:
        return 'Hips drop during hold phase';
      case FaultType.kneeCollapse:
        return 'Knees collapse inward';

      // Dead bug faults
      case FaultType.deadBugRibFlare:
        return 'Ribs flare out during movement';
      case FaultType.deadBugHipShift:
        return 'Hips shift during limb movement';
      case FaultType.deadBugIncomplete:
        return 'Incomplete range of motion';

      // Shoulder rotation faults
      case FaultType.shoulderRotationIncomplete:
        return 'Incomplete range of shoulder rotation';
      case FaultType.shoulderCompensation:
        return 'Compensatory movement patterns';
      case FaultType.shoulderRange:
        return 'Limited shoulder mobility';
    }
  }

  List<String> get correctiveTips {
    switch (this) {
      // Squat faults
      case FaultType.squatShallow:
        return [
          'Practice box squats to build depth awareness',
          'Focus on sitting back into your hips',
          'Use a mirror to monitor depth'
        ];
      case FaultType.kneeValgus:
        return [
          'Place a resistance band around knees',
          'Focus on pushing knees out over toes',
          'Strengthen hip abductors with side-lying leg lifts'
        ];
      case FaultType.kneeVarus:
        return [
          'Practice squats with feet slightly wider',
          'Focus on keeping knees tracking over feet',
          'Strengthen hip adductors'
        ];
      case FaultType.backRounding:
        return [
          'Maintain neutral spine throughout movement',
          'Brace your core before descending',
          'Practice wall squats for form'
        ];
      case FaultType.noseOverToes:
        return [
          'Focus on sitting back into hips first',
          'Keep chest up and core braced',
          'Practice goblet squats for balance'
        ];
      case FaultType.heelLift:
        return [
          'Ensure weight stays in heels',
          'Practice with raised heels on plates',
          'Improve ankle mobility'
        ];
      case FaultType.asymmetricalSquat:
        return [
          'Practice single-leg exercises for balance',
          'Focus on even weight distribution',
          'Address any muscle imbalances'
        ];

      // Hip hinge faults
      case FaultType.hipHingeInsufficient:
        return [
          'Practice wall hip hinges',
          'Focus on pushing hips back first',
          'Use a dowel rod along your spine for feedback'
        ];
      case FaultType.backRoundingHinge:
        return [
          'Maintain neutral spine throughout',
          'Keep chest up and core braced',
          'Practice with lighter loads'
        ];
      case FaultType.kneeFlexionExcessive:
        return [
          'Focus on hip flexion over knee flexion',
          'Practice Romanian deadlifts',
          'Use a dowel rod for feedback'
        ];
      case FaultType.hipShift:
        return [
          'Focus on even weight distribution',
          'Practice single-leg exercises',
          'Address any muscle imbalances'
        ];

      // Pushup faults
      case FaultType.pushupIncomplete:
        return [
          'Practice with hands elevated on bench',
          'Focus on controlled full range of motion',
          'Use a mirror to monitor depth'
        ];
      case FaultType.backSagging:
        return [
          'Brace your core throughout movement',
          'Practice planks for core strength',
          'Keep hips in line with shoulders'
        ];
      case FaultType.headDropping:
        return [
          'Keep your head in neutral position',
          'Look slightly ahead, not down',
          'Practice with a mirror for feedback'
        ];
      case FaultType.handPosition:
        return [
          'Place hands slightly wider than shoulders',
          'Keep fingers pointing forward',
          'Distribute weight evenly across hands'
        ];
      case FaultType.elbowFlare:
        return [
          'Keep elbows at 45-degree angle',
          'Focus on pulling elbows down and back',
          'Practice with bands for muscle memory'
        ];

      // Plank faults
      case FaultType.plankSagging:
        return [
          'Brace your core and squeeze glutes',
          'Practice with a mirror for feedback',
          'Start with shorter holds and build up'
        ];
      case FaultType.plankRounding:
        return [
          'Keep shoulders over elbows',
          'Maintain neutral spine alignment',
          'Practice with a dowel rod for feedback'
        ];
      case FaultType.headPosition:
        return [
          'Keep your head in neutral position',
          'Look at the ground slightly ahead',
          'Avoid looking up or down'
        ];
      case FaultType.hipHeight:
        return [
          'Keep hips in line with shoulders',
          'Avoid piking or sagging',
          'Practice with a mirror for feedback'
        ];

      // Glute bridge faults
      case FaultType.bridgeIncomplete:
        return [
          'Focus on full hip extension',
          'Squeeze glutes at the top',
          'Practice with a mirror for feedback'
        ];
      case FaultType.hipDrop:
        return [
          'Maintain glute engagement throughout',
          'Keep hips level during hold',
          'Practice with shorter holds first'
        ];
      case FaultType.kneeCollapse:
        return [
          'Keep knees in line with feet',
          'Place resistance band around knees',
          'Focus on pushing knees out'
        ];

      // Dead bug faults
      case FaultType.deadBugRibFlare:
        return [
          'Keep ribs down and core braced',
          'Practice breathing exercises',
          'Start with arms only, then add legs'
        ];
      case FaultType.deadBugHipShift:
        return [
          'Maintain neutral pelvis throughout',
          'Keep hips level during movement',
          'Practice with a mirror for feedback'
        ];
      case FaultType.deadBugIncomplete:
        return [
          'Focus on full range of motion',
          'Move slowly and controlled',
          'Practice with smaller movements first'
        ];

      // Shoulder rotation faults
      case FaultType.shoulderRotationIncomplete:
        return [
          'Focus on full range of motion',
          'Move slowly and controlled',
          'Practice with lighter resistance'
        ];
      case FaultType.shoulderCompensation:
        return [
          'Focus on isolated shoulder movement',
          'Avoid using other body parts',
          'Practice with a mirror for feedback'
        ];
      case FaultType.shoulderRange:
        return [
          'Work on shoulder mobility exercises',
          'Practice with lighter resistance',
          'Focus on smooth, controlled movement'
        ];
    }
  }

  SeverityLevel getDefaultSeverity() {
    switch (this) {
      // Critical faults (safety concerns)
      case FaultType.kneeValgus:
      case FaultType.kneeVarus:
      case FaultType.backRounding:
      case FaultType.backRoundingHinge:
        return SeverityLevel.critical;

      // Major faults (significant form issues)
      case FaultType.squatShallow:
      case FaultType.noseOverToes:
      case FaultType.hipHingeInsufficient:
      case FaultType.pushupIncomplete:
      case FaultType.backSagging:
      case FaultType.plankSagging:
      case FaultType.plankRounding:
        return SeverityLevel.major;

      // Minor faults (refinement issues)
      default:
        return SeverityLevel.minor;
    }
  }
}