"""
Unit tests for exercise heuristics
"""

import unittest
from datetime import datetime
from mobile_app.lib.core.services.exercise_heuristics import ExerciseHeuristics
from mobile_app.lib.core.models.pose_result import PoseResult
from mobile_app.lib.core.models.pose_keypoint import PoseKeypoint
from mobile_app.lib.core.models.exercise_type import ExerciseType
from mobile_app.lib.core.models.fault_type import FaultType, SeverityLevel


class TestExerciseHeuristics(unittest.TestCase):
    
    def setUp(self):
        self.heuristics = ExerciseHeuristics()
        self.calibration_data = {
            'shoulder_width': 1.0,
            'hip_height': 1.2,
            'camera_preset': 'side'
        }
    
    def create_test_pose(self, **keypoint_overrides):
        """Create a test pose with default keypoints, allowing overrides"""
        default_keypoints = {
            'nose': (0.5, 0.1, 0.9),
            'left_eye': (0.48, 0.12, 0.9),
            'right_eye': (0.52, 0.12, 0.9),
            'left_ear': (0.46, 0.15, 0.9),
            'right_ear': (0.54, 0.15, 0.9),
            'left_shoulder': (0.4, 0.2, 0.9),
            'right_shoulder': (0.6, 0.2, 0.9),
            'left_elbow': (0.35, 0.4, 0.9),
            'right_elbow': (0.65, 0.4, 0.9),
            'left_wrist': (0.3, 0.6, 0.9),
            'right_wrist': (0.7, 0.6, 0.9),
            'left_hip': (0.45, 0.6, 0.9),
            'right_hip': (0.55, 0.6, 0.9),
            'left_knee': (0.43, 0.8, 0.9),
            'right_knee': (0.57, 0.8, 0.9),
            'left_ankle': (0.41, 0.95, 0.9),
            'right_ankle': (0.59, 0.95, 0.9),
        }
        
        # Apply overrides
        default_keypoints.update(keypoint_overrides)
        
        keypoints = []
        for i, (name, (x, y, confidence)) in enumerate(default_keypoints.items()):
            keypoints.append(PoseKeypoint(id=i, x=x, y=y, confidence=confidence, name=name))
        
        return PoseResult(
            keypoints=keypoints,
            confidence=0.9,
            timestamp=datetime.now()
        )
    
    def test_squat_knee_valgus_detection(self):
        """Test knee valgus detection in squat"""
        # Create pose with knee valgus (knees collapsing inward)
        pose = self.create_test_pose(
            left_knee=(0.47, 0.8, 0.9),   # Knee shifted inward
            right_knee=(0.53, 0.8, 0.9), # Knee shifted inward
            left_ankle=(0.41, 0.95, 0.9),
            right_ankle=(0.59, 0.95, 0.9)
        )
        
        faults = self.heuristics.analyzePose(pose, ExerciseType.squat, self.calibration_data)
        
        # Should detect knee valgus
        valgus_faults = [f for f in faults if f.faultType == FaultType.kneeValgus]
        self.assertGreater(len(valgus_faults), 0)
        self.assertEqual(valgus_faults[0].severity, SeverityLevel.critical)
    
    def test_squat_shallow_detection(self):
        """Test shallow squat detection in rep analysis"""
        # Create poses representing a shallow squat rep
        poses = []
        
        # Starting position (standing)
        poses.append(self.create_test_pose(
            left_hip=(0.45, 0.6, 0.9),
            right_hip=(0.55, 0.6, 0.9),
            left_knee=(0.43, 0.8, 0.9),
            right_knee=(0.57, 0.8, 0.9)
        ))
        
        # Bottom position (shallow - hip angle > 90 degrees)
        poses.append(self.create_test_pose(
            left_hip=(0.45, 0.7, 0.9),  # Not deep enough
            right_hip=(0.55, 0.7, 0.9),
            left_knee=(0.43, 0.85, 0.9),
            right_knee=(0.57, 0.85, 0.9)
        ))
        
        # Back to standing
        poses.append(self.create_test_pose(
            left_hip=(0.45, 0.6, 0.9),
            right_hip=(0.55, 0.6, 0.9),
            left_knee=(0.43, 0.8, 0.9),
            right_knee=(0.57, 0.8, 0.9)
        ))
        
        faults = self.heuristics.analyzeRep(poses, ExerciseType.squat, self.calibration_data)
        
        # Should detect shallow squat
        shallow_faults = [f for f in faults if f.faultType == FaultType.squatShallow]
        self.assertGreater(len(shallow_faults), 0)
        self.assertEqual(shallow_faults[0].severity, SeverityLevel.major)
    
    def test_pushup_back_sagging_detection(self):
        """Test back sagging detection in pushup"""
        # Create pose with back sagging (hips lower than shoulders)
        pose = self.create_test_pose(
            left_shoulder=(0.4, 0.3, 0.9),
            right_shoulder=(0.6, 0.3, 0.9),
            left_hip=(0.45, 0.7, 0.9),   # Hips too low
            right_hip=(0.55, 0.7, 0.9),
            left_ankle=(0.41, 0.95, 0.9),
            right_ankle=(0.59, 0.95, 0.9)
        )
        
        faults = self.heuristics.analyzePose(pose, ExerciseType.pushup, self.calibration_data)
        
        # Should detect back sagging
        sagging_faults = [f for f in faults if f.faultType == FaultType.backSagging]
        self.assertGreater(len(sagging_faults), 0)
        self.assertEqual(sagging_faults[0].severity, SeverityLevel.major)
    
    def test_plank_hip_sagging_detection(self):
        """Test hip sagging detection in plank"""
        # Create pose with hip sagging
        pose = self.create_test_pose(
            left_shoulder=(0.4, 0.3, 0.9),
            right_shoulder=(0.6, 0.3, 0.9),
            left_hip=(0.45, 0.8, 0.9),   # Hips sagging
            right_hip=(0.55, 0.8, 0.9),
            left_ankle=(0.41, 0.95, 0.9),
            right_ankle=(0.59, 0.95, 0.9)
        )
        
        faults = self.heuristics.analyzePose(pose, ExerciseType.plank, self.calibration_data)
        
        # Should detect hip sagging
        sagging_faults = [f for f in faults if f.faultType == FaultType.plankSagging]
        self.assertGreater(len(sagging_faults), 0)
        self.assertEqual(sagging_faults[0].severity, SeverityLevel.major)
    
    def test_hip_hinge_insufficient_detection(self):
        """Test insufficient hip hinge detection"""
        # Create poses representing insufficient hip hinge
        poses = []
        
        # Starting position
        poses.append(self.create_test_pose(
            left_hip=(0.45, 0.6, 0.9),
            right_hip=(0.55, 0.6, 0.9),
            left_knee=(0.43, 0.8, 0.9),
            right_knee=(0.57, 0.8, 0.9)
        ))
        
        # Bottom position (insufficient hip flexion)
        poses.append(self.create_test_pose(
            left_hip=(0.45, 0.65, 0.9),  # Not enough hip flexion
            right_hip=(0.55, 0.65, 0.9),
            left_knee=(0.43, 0.75, 0.9),  # Too much knee flexion
            right_knee=(0.57, 0.75, 0.9)
        ))
        
        # Back to start
        poses.append(self.create_test_pose(
            left_hip=(0.45, 0.6, 0.9),
            right_hip=(0.55, 0.6, 0.9),
            left_knee=(0.43, 0.8, 0.9),
            right_knee=(0.57, 0.8, 0.9)
        ))
        
        faults = self.heuristics.analyzeRep(poses, ExerciseType.hipHinge, self.calibration_data)
        
        # Should detect insufficient hip hinge
        hinge_faults = [f for f in faults if f.faultType == FaultType.hipHingeInsufficient]
        self.assertGreater(len(hinge_faults), 0)
        self.assertEqual(hinge_faults[0].severity, SeverityLevel.major)
    
    def test_no_faults_detected_for_good_form(self):
        """Test that no faults are detected for good form"""
        # Create pose with good form
        pose = self.create_test_pose()  # Uses default good positions
        
        faults = self.heuristics.analyzePose(pose, ExerciseType.squat, self.calibration_data)
        
        # Should detect minimal or no faults
        self.assertLess(len(faults), 2)  # Allow for minor variations
    
    def test_fault_severity_assignment(self):
        """Test that faults are assigned appropriate severity levels"""
        # Create pose with critical fault (knee valgus)
        pose = self.create_test_pose(
            left_knee=(0.47, 0.8, 0.9),   # Knee valgus
            right_knee=(0.53, 0.8, 0.9)
        )
        
        faults = self.heuristics.analyzePose(pose, ExerciseType.squat, self.calibration_data)
        
        # Critical faults should be assigned critical severity
        critical_faults = [f for f in faults if f.severity == SeverityLevel.critical]
        self.assertGreater(len(critical_faults), 0)
    
    def test_feedback_confidence_scoring(self):
        """Test that feedback has appropriate confidence scores"""
        pose = self.create_test_pose(
            left_knee=(0.47, 0.8, 0.9),   # Clear knee valgus
            right_knee=(0.53, 0.8, 0.9)
        )
        
        faults = self.heuristics.analyzePose(pose, ExerciseType.squat, self.calibration_data)
        
        # All faults should have reasonable confidence scores
        for fault in faults:
            self.assertGreaterEqual(fault.confidence, 0.5)
            self.assertLessEqual(fault.confidence, 1.0)


class TestSyntheticDataValidation(unittest.TestCase):
    """Test with synthetic data to validate heuristic accuracy"""
    
    def setUp(self):
        self.heuristics = ExerciseHeuristics()
        self.calibration_data = {
            'shoulder_width': 1.0,
            'hip_height': 1.2,
            'camera_preset': 'side'
        }
    
    def test_synthetic_squat_sequence_validation(self):
        """Test validation with synthetic squat sequence"""
        # Create synthetic squat sequence with known faults
        poses = []
        
        # Frame 1: Starting position
        poses.append(self.create_synthetic_pose(
            hip_y=0.6, knee_y=0.8, ankle_y=0.95,
            knee_x_offset=0.0  # No valgus
        ))
        
        # Frame 2: Descent - shallow
        poses.append(self.create_synthetic_pose(
            hip_y=0.7, knee_y=0.85, ankle_y=0.95,  # Shallow depth
            knee_x_offset=0.0
        ))
        
        # Frame 3: Bottom - knee valgus
        poses.append(self.create_synthetic_pose(
            hip_y=0.75, knee_y=0.9, ankle_y=0.95,
            knee_x_offset=0.05  # Knee valgus
        ))
        
        # Frame 4: Ascent
        poses.append(self.create_synthetic_pose(
            hip_y=0.65, knee_y=0.85, ankle_y=0.95,
            knee_x_offset=0.0
        ))
        
        # Frame 5: Standing
        poses.append(self.create_synthetic_pose(
            hip_y=0.6, knee_y=0.8, ankle_y=0.95,
            knee_x_offset=0.0
        ))
        
        faults = self.heuristics.analyzeRep(poses, ExerciseType.squat, self.calibration_data)
        
        # Should detect both shallow squat and knee valgus
        fault_types = [f.faultType for f in faults]
        
        self.assertIn(FaultType.squatShallow, fault_types)
        self.assertIn(FaultType.kneeValgus, fault_types)
    
    def create_synthetic_pose(self, hip_y=0.6, knee_y=0.8, ankle_y=0.95, knee_x_offset=0.0):
        """Create synthetic pose with specified parameters"""
        keypoints = [
            PoseKeypoint(id=0, x=0.5, y=0.1, confidence=0.9, name='nose'),
            PoseKeypoint(id=1, x=0.4, y=0.2, confidence=0.9, name='left_shoulder'),
            PoseKeypoint(id=2, x=0.6, y=0.2, confidence=0.9, name='right_shoulder'),
            PoseKeypoint(id=3, x=0.45, y=hip_y, confidence=0.9, name='left_hip'),
            PoseKeypoint(id=4, x=0.55, y=hip_y, confidence=0.9, name='right_hip'),
            PoseKeypoint(id=5, x=0.43 + knee_x_offset, y=knee_y, confidence=0.9, name='left_knee'),
            PoseKeypoint(id=6, x=0.57 - knee_x_offset, y=knee_y, confidence=0.9, name='right_knee'),
            PoseKeypoint(id=7, x=0.41, y=ankle_y, confidence=0.9, name='left_ankle'),
            PoseKeypoint(id=8, x=0.59, y=ankle_y, confidence=0.9, name='right_ankle'),
        ]
        
        return PoseResult(
            keypoints=keypoints,
            confidence=0.9,
            timestamp=datetime.now()
        )


if __name__ == '__main__':
    unittest.main()