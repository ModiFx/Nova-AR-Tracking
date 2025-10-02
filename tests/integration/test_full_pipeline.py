"""
Integration tests for the full exercise analysis pipeline
"""

import unittest
from datetime import datetime, timedelta
from mobile_app.lib.core.services.pose_detection_service import PoseDetectionService
from mobile_app.lib.core.services.pose_preprocessing_service import PosePreprocessingService
from mobile_app.lib.core.services.feature_extraction_service import FeatureExtractionService
from mobile_app.lib.core.services.exercise_heuristics import ExerciseHeuristics
from mobile_app.lib.core.services.feedback_controller import FeedbackController
from mobile_app.lib.core.services.audio_feedback_service import AudioFeedbackService
from mobile_app.lib.core.models.exercise_type import ExerciseType
from mobile_app.lib.core.models.fault_type import FaultType, SeverityLevel


class TestFullPipeline(unittest.TestCase):
    """Test the complete exercise analysis pipeline"""
    
    def setUp(self):
        self.pose_detection = PoseDetectionService()
        self.preprocessing = PosePreprocessingService()
        self.feature_extraction = FeatureExtractionService()
        self.heuristics = ExerciseHeuristics()
        self.feedback_controller = FeedbackController()
        self.audio_service = AudioFeedbackService()
        
        self.calibration_data = {
            'shoulder_width': 1.0,
            'hip_height': 1.2,
            'camera_preset': 'side'
        }
    
    def tearDown(self):
        self.pose_detection.dispose()
        self.preprocessing.dispose()
        self.audio_service.dispose()
    
    async def test_complete_squat_analysis_pipeline(self):
        """Test complete pipeline for squat analysis"""
        # Mock image data (in real implementation, this would be camera frames)
        mock_image_data = self.generate_mock_image_data()
        
        # Step 1: Pose Detection
        pose_result = await self.pose_detection.detectPose(mock_image_data)
        self.assertIsNotNone(pose_result)
        
        # Step 2: Preprocessing
        processed_pose = self.preprocessing.processPose(pose_result)
        self.assertIsNotNone(processed_pose)
        
        # Step 3: Feature Extraction
        features = self.feature_extraction.extractPerFrameFeatures(processed_pose)
        self.assertGreater(len(features), 0)
        
        # Step 4: Heuristic Analysis
        faults = self.heuristics.analyzePose(
            processed_pose, 
            ExerciseType.squat, 
            self.calibration_data
        )
        
        # Step 5: Feedback Control
        real_time_feedbacks = self.feedback_controller.processPoseAnalysis(
            faults,
            ExerciseType.squat,
            datetime.now()
        )
        
        # Step 6: Audio Feedback
        for feedback in real_time_feedbacks:
            await self.audio_service.provideFeedback(feedback)
        
        # Verify pipeline results
        self.assertIsInstance(faults, list)
        self.assertIsInstance(real_time_feedbacks, list)
    
    async def test_rep_level_analysis_pipeline(self):
        """Test pipeline for rep-level analysis"""
        # Generate mock pose sequence for a complete rep
        pose_sequence = self.generate_mock_squat_rep()
        
        processed_poses = []
        all_faults = []
        
        # Process each pose in the sequence
        for pose_data in pose_sequence:
            # Mock pose detection result
            pose_result = self.create_mock_pose_result(pose_data)
            
            # Process through pipeline
            processed_pose = self.preprocessing.processPose(pose_result)
            processed_poses.append(processed_pose)
            
            # Analyze for faults
            faults = self.heuristics.analyzePose(
                processed_pose,
                ExerciseType.squat,
                self.calibration_data
            )
            all_faults.extend(faults)
        
        # Rep-level analysis
        rep_faults = self.heuristics.analyzeRep(
            processed_poses,
            ExerciseType.squat,
            self.calibration_data
        )
        
        # Feature extraction for the entire rep
        temporal_features = self.feature_extraction.extractTemporalFeatures(processed_poses)
        
        # Verify results
        self.assertGreater(len(processed_poses), 0)
        self.assertIsInstance(rep_faults, list)
        self.assertGreater(len(temporal_features), 0)
    
    async def test_feedback_controller_integration(self):
        """Test feedback controller with real heuristics"""
        # Create pose with known fault
        pose_with_fault = self.create_pose_with_knee_valgus()
        processed_pose = self.preprocessing.processPose(pose_with_fault)
        
        # Analyze for faults
        detected_faults = self.heuristics.analyzePose(
            processed_pose,
            ExerciseType.squat,
            self.calibration_data
        )
        
        # Process through feedback controller
        eligible_feedbacks = self.feedback_controller.processPoseAnalysis(
            detected_faults,
            ExerciseType.squat,
            datetime.now()
        )
        
        # Verify conservative feedback behavior
        self.assertLessEqual(len(eligible_feedbacks), len(detected_faults))
        
        # All eligible feedbacks should meet real-time criteria
        for feedback in eligible_feedbacks:
            self.assertTrue(feedback.isRealTimeEligible)
            self.assertIn(feedback.severity, [SeverityLevel.major, SeverityLevel.critical])
            self.assertGreaterEqual(feedback.confidence, 0.9)
    
    async def test_audio_feedback_integration(self):
        """Test audio feedback integration"""
        # Initialize audio service
        await self.audio_service.initialize()
        
        # Create test feedback
        from mobile_app.lib.core.models.feedback_result import FeedbackResult
        
        test_feedback = FeedbackResult(
            faultType=FaultType.kneeValgus,
            severity=SeverityLevel.critical,
            confidence=0.95,
            message="Keep knees out over toes",
            correctiveTips=["Place resistance band around knees", "Focus on pushing knees out"],
            timestamp=datetime.now(),
            evidence={"deviation_ratio": 0.15}
        )
        
        # Provide audio feedback
        await self.audio_service.provideFeedback(test_feedback)
        
        # Verify audio service is working
        settings = self.audio_service.getSettings()
        self.assertTrue(settings['is_initialized'])
    
    def test_latency_requirements(self):
        """Test that pipeline meets latency requirements"""
        import time
        
        # Mock pose detection (simplified for testing)
        mock_image_data = self.generate_mock_image_data()
        
        start_time = time.time()
        
        # Simulate pipeline steps
        pose_result = self.create_mock_pose_result()
        processed_pose = self.preprocessing.processPose(pose_result)
        features = self.feature_extraction.extractPerFrameFeatures(processed_pose)
        faults = self.heuristics.analyzePose(
            processed_pose,
            ExerciseType.squat,
            self.calibration_data
        )
        
        end_time = time.time()
        processing_time = (end_time - start_time) * 1000  # Convert to milliseconds
        
        # Should meet latency requirements (target < 400ms, ideal < 200ms)
        self.assertLess(processing_time, 400)  # Target requirement
        # Note: In real implementation, this would include pose detection time
    
    def generate_mock_image_data(self):
        """Generate mock image data for testing"""
        # Mock 192x192 RGB image data
        import random
        image_data = []
        for i in range(192):
            row = []
            for j in range(192):
                # Generate random RGB values
                row.append(random.randint(0, 255))
            image_data.append(row)
        return image_data
    
    def create_mock_pose_result(self, pose_data=None):
        """Create mock pose result for testing"""
        from mobile_app.lib.core.models.pose_result import PoseResult
        from mobile_app.lib.core.models.pose_keypoint import PoseKeypoint
        
        if pose_data is None:
            pose_data = {
                'left_shoulder': (0.4, 0.2, 0.9),
                'right_shoulder': (0.6, 0.2, 0.9),
                'left_hip': (0.45, 0.6, 0.9),
                'right_hip': (0.55, 0.6, 0.9),
                'left_knee': (0.43, 0.8, 0.9),
                'right_knee': (0.57, 0.8, 0.9),
                'left_ankle': (0.41, 0.95, 0.9),
                'right_ankle': (0.59, 0.95, 0.9),
            }
        
        keypoints = []
        for i, (name, (x, y, confidence)) in enumerate(pose_data.items()):
            keypoints.append(PoseKeypoint(id=i, x=x, y=y, confidence=confidence, name=name))
        
        return PoseResult(
            keypoints=keypoints,
            confidence=0.9,
            timestamp=datetime.now()
        )
    
    def create_pose_with_knee_valgus(self):
        """Create pose with knee valgus fault"""
        pose_data = {
            'left_shoulder': (0.4, 0.2, 0.9),
            'right_shoulder': (0.6, 0.2, 0.9),
            'left_hip': (0.45, 0.6, 0.9),
            'right_hip': (0.55, 0.6, 0.9),
            'left_knee': (0.47, 0.8, 0.9),  # Knee valgus
            'right_knee': (0.53, 0.8, 0.9),  # Knee valgus
            'left_ankle': (0.41, 0.95, 0.9),
            'right_ankle': (0.59, 0.95, 0.9),
        }
        return self.create_mock_pose_result(pose_data)
    
    def generate_mock_squat_rep(self):
        """Generate mock pose sequence for a squat rep"""
        rep_poses = []
        
        # Standing position
        rep_poses.append({
            'left_hip': (0.45, 0.6, 0.9),
            'right_hip': (0.55, 0.6, 0.9),
            'left_knee': (0.43, 0.8, 0.9),
            'right_knee': (0.57, 0.8, 0.9),
        })
        
        # Descent
        rep_poses.append({
            'left_hip': (0.45, 0.65, 0.9),
            'right_hip': (0.55, 0.65, 0.9),
            'left_knee': (0.43, 0.85, 0.9),
            'right_knee': (0.57, 0.85, 0.9),
        })
        
        # Bottom position (with knee valgus)
        rep_poses.append({
            'left_hip': (0.45, 0.75, 0.9),
            'right_hip': (0.55, 0.75, 0.9),
            'left_knee': (0.47, 0.9, 0.9),  # Knee valgus
            'right_knee': (0.53, 0.9, 0.9),  # Knee valgus
        })
        
        # Ascent
        rep_poses.append({
            'left_hip': (0.45, 0.65, 0.9),
            'right_hip': (0.55, 0.65, 0.9),
            'left_knee': (0.43, 0.85, 0.9),
            'right_knee': (0.57, 0.85, 0.9),
        })
        
        # Back to standing
        rep_poses.append({
            'left_hip': (0.45, 0.6, 0.9),
            'right_hip': (0.55, 0.6, 0.9),
            'left_knee': (0.43, 0.8, 0.9),
            'right_knee': (0.57, 0.8, 0.9),
        })
        
        return rep_poses


class TestSystemIntegration(unittest.TestCase):
    """Test system-level integration"""
    
    def test_exercise_type_compatibility(self):
        """Test that all exercise types are properly supported"""
        from mobile_app.lib.core.models.exercise_type import ExerciseType
        from mobile_app.lib.core.services.exercise_heuristics import ExerciseHeuristics
        
        heuristics = ExerciseHeuristics()
        calibration_data = {'shoulder_width': 1.0, 'hip_height': 1.2, 'camera_preset': 'side'}
        
        # Create a basic test pose
        from mobile_app.lib.core.models.pose_result import PoseResult
        from mobile_app.lib.core.models.pose_keypoint import PoseKeypoint
        
        keypoints = [
            PoseKeypoint(id=0, x=0.5, y=0.5, confidence=0.9, name='nose'),
            PoseKeypoint(id=1, x=0.4, y=0.4, confidence=0.9, name='left_shoulder'),
            PoseKeypoint(id=2, x=0.6, y=0.4, confidence=0.9, name='right_shoulder'),
        ]
        
        test_pose = PoseResult(
            keypoints=keypoints,
            confidence=0.9,
            timestamp=datetime.now()
        )
        
        # Test all exercise types
        for exercise_type in ExerciseType:
            faults = heuristics.analyzePose(test_pose, exercise_type, calibration_data)
            self.assertIsInstance(faults, list)
    
    def test_fault_type_coverage(self):
        """Test that all fault types are properly defined"""
        from mobile_app.lib.core.models.fault_type import FaultType
        
        # Test that all fault types have proper attributes
        for fault_type in FaultType:
            self.assertIsNotNone(fault_type.displayName)
            self.assertIsNotNone(fault_type.description)
            self.assertGreater(len(fault_type.correctiveTips), 0)
            self.assertIsNotNone(fault_type.getDefaultSeverity())


if __name__ == '__main__':
    unittest.main()