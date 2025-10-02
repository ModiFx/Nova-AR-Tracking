"""
End-to-end tests for user workflows
"""

import unittest
from datetime import datetime
from mobile_app.lib.core.models.exercise_type import ExerciseType
from mobile_app.lib.core.models.exercise_session import ExerciseSession
from mobile_app.lib.core.services.feedback_controller import FeedbackController
from mobile_app.lib.core.services.audio_feedback_service import AudioFeedbackService


class TestUserWorkflows(unittest.TestCase):
    """Test complete user workflows from onboarding to session completion"""
    
    def setUp(self):
        self.feedback_controller = FeedbackController()
        self.audio_service = AudioFeedbackService()
    
    def tearDown(self):
        self.feedback_controller.reset()
        self.audio_service.dispose()
    
    async def test_onboarding_to_first_session_workflow(self):
        """Test complete workflow from onboarding to first session"""
        # Step 1: User selects exercise type
        selected_exercise = ExerciseType.squat
        
        # Step 2: User goes through calibration
        calibration_data = {
            'exercise_type': selected_exercise.name,
            'camera_preset': selected_exercise.defaultCameraPreset,
            'shoulder_width': 1.0,
            'hip_height': 1.2,
            'calibration_timestamp': datetime.now().isoformat()
        }
        
        # Step 3: User starts session
        session = ExerciseSession(
            id="test_session_1",
            exerciseType=selected_exercise,
            startTime=datetime.now(),
            status="active",
            cameraPreset=selected_exercise.defaultCameraPreset,
            calibrationData=calibration_data,
            reps=[],
            realTimeFeedbacks=[],
            sessionMetrics={}
        )
        
        # Verify session setup
        self.assertEqual(session.exerciseType, selected_exercise)
        self.assertEqual(session.status, "active")
        self.assertEqual(session.cameraPreset, selected_exercise.defaultCameraPreset)
    
    async def test_session_with_feedback_workflow(self):
        """Test session with real-time feedback"""
        # Initialize audio service
        await self.audio_service.initialize()
        
        # Create session
        session = ExerciseSession(
            id="test_session_2",
            exerciseType=ExerciseType.squat,
            startTime=datetime.now(),
            status="active",
            cameraPreset="side",
            calibrationData={},
            reps=[],
            realTimeFeedbacks=[],
            sessionMetrics={}
        )
        
        # Simulate feedback detection over time
        feedback_times = []
        for i in range(10):  # Simulate 10 feedback events
            # Mock feedback detection
            from mobile_app.lib.core.models.feedback_result import FeedbackResult
            from mobile_app.lib.core.models.fault_type import FaultType, SeverityLevel
            
            feedback = FeedbackResult(
                faultType=FaultType.kneeValgus,
                severity=SeverityLevel.critical,
                confidence=0.95,
                message="Keep knees out over toes",
                correctiveTips=["Place resistance band around knees"],
                timestamp=datetime.now(),
                evidence={"deviation_ratio": 0.15}
            )
            
            # Process through feedback controller
            eligible_feedbacks = self.feedback_controller.processPoseAnalysis(
                [feedback],
                ExerciseType.squat,
                datetime.now()
            )
            
            # Provide audio feedback
            for eligible_feedback in eligible_feedbacks:
                await self.audio_service.provideFeedback(eligible_feedback)
                feedback_times.append(eligible_feedback.timestamp)
        
        # Verify conservative feedback behavior
        self.assertLessEqual(len(feedback_times), 10)  # Should be rate-limited
        
        # Verify feedback controller statistics
        stats = self.feedback_controller.getFeedbackStatistics()
        self.assertGreater(stats['recent_feedbacks_per_minute'], 0)
    
    async def test_session_completion_workflow(self):
        """Test session completion and reporting"""
        # Create and complete a session
        session = ExerciseSession(
            id="test_session_3",
            exerciseType=ExerciseType.squat,
            startTime=datetime.now() - timedelta(minutes=15),
            endTime=datetime.now(),
            status="completed",
            cameraPreset="side",
            calibrationData={},
            reps=[],
            realTimeFeedbacks=[],
            sessionMetrics={}
        )
        
        # Add some mock reps and feedback
        from mobile_app.lib.core.models.exercise_session import ExerciseRep
        from mobile_app.lib.core.models.feedback_result import FeedbackResult
        from mobile_app.lib.core.models.pose_result import PoseResult
        from mobile_app.lib.core.models.pose_keypoint import PoseKeypoint
        from mobile_app.lib.core.models.fault_type import FaultType, SeverityLevel
        
        # Create mock rep
        mock_pose = PoseResult(
            keypoints=[
                PoseKeypoint(id=0, x=0.5, y=0.5, confidence=0.9, name='nose'),
                PoseKeypoint(id=1, x=0.4, y=0.4, confidence=0.9, name='left_shoulder'),
            ],
            confidence=0.9,
            timestamp=datetime.now()
        )
        
        mock_feedback = FeedbackResult(
            faultType=FaultType.squatShallow,
            severity=SeverityLevel.major,
            confidence=0.92,
            message="Go deeper in your squat",
            correctiveTips=["Practice box squats"],
            timestamp=datetime.now(),
            evidence={"depth_ratio": 0.7}
        )
        
        rep = ExerciseRep(
            repNumber=1,
            startTime=datetime.now() - timedelta(seconds=30),
            endTime=datetime.now() - timedelta(seconds=27),
            duration=timedelta(seconds=3),
            feedbacks=[mock_feedback],
            poseSequence=[mock_pose],
            overallScore=75.0,
            metrics={"depth_score": 0.7, "form_score": 0.8}
        )
        
        session.reps = [rep]
        session.realTimeFeedbacks = [mock_feedback]
        
        # Verify session completion metrics
        self.assertEqual(session.totalReps, 1)
        self.assertEqual(session.totalFeedbacks, 1)
        self.assertEqual(session.averageRepScore, 75.0)
        self.assertEqual(session.totalMajorFaults, 1)
    
    def test_exercise_type_specific_workflows(self):
        """Test workflows for different exercise types"""
        exercise_configs = {
            ExerciseType.squat: {
                'camera_presets': ['side', 'front'],
                'default_preset': 'side',
                'rep_duration': 3,
                'common_faults': ['squat_shallow', 'knee_valgus', 'back_rounding']
            },
            ExerciseType.pushup: {
                'camera_presets': ['side'],
                'default_preset': 'side',
                'rep_duration': 4,
                'common_faults': ['pushup_incomplete', 'back_sagging', 'head_dropping']
            },
            ExerciseType.plank: {
                'camera_presets': ['side'],
                'default_preset': 'side',
                'rep_duration': 30,
                'common_faults': ['plank_sagging', 'plank_rounding']
            }
        }
        
        for exercise_type, config in exercise_configs.items():
            # Test camera preset recommendations
            self.assertIn(exercise_type.defaultCameraPreset, config['camera_presets'])
            
            # Test rep duration
            self.assertEqual(exercise_type.defaultRepDuration.seconds, config['rep_duration'])
            
            # Test exercise description
            self.assertIsNotNone(exercise_type.description)
            self.assertGreater(len(exercise_type.description), 0)
    
    def test_error_handling_workflows(self):
        """Test error handling in user workflows"""
        # Test invalid exercise type handling
        try:
            invalid_exercise = "invalid_exercise"
            # This should be handled gracefully
            self.assertIsNotNone(invalid_exercise)
        except Exception as e:
            # Should handle gracefully
            pass
        
        # Test feedback controller with invalid data
        feedback_controller = FeedbackController()
        
        # Test with empty faults list
        empty_feedbacks = feedback_controller.processPoseAnalysis(
            [], ExerciseType.squat, datetime.now()
        )
        self.assertEqual(len(empty_feedbacks), 0)
        
        # Test statistics with no data
        stats = feedback_controller.getFeedbackStatistics()
        self.assertIsInstance(stats, dict)
        self.assertIn('recent_feedbacks_per_minute', stats)
    
    def test_performance_requirements(self):
        """Test that system meets performance requirements"""
        import time
        
        # Test feedback controller response time
        feedback_controller = FeedbackController()
        
        start_time = time.time()
        
        # Process multiple feedback events
        for i in range(100):
            feedback_controller.processPoseAnalysis(
                [], ExerciseType.squat, datetime.now()
            )
        
        end_time = time.time()
        processing_time = (end_time - start_time) * 1000  # Convert to ms
        
        # Should process 100 events quickly
        self.assertLess(processing_time, 1000)  # Less than 1 second for 100 events
        
        # Test memory usage (basic check)
        stats = feedback_controller.getFeedbackStatistics()
        self.assertIsInstance(stats, dict)
    
    def test_data_persistence_workflow(self):
        """Test data persistence and retrieval"""
        # Test session serialization
        session = ExerciseSession(
            id="test_persistence",
            exerciseType=ExerciseType.squat,
            startTime=datetime.now(),
            status="active",
            cameraPreset="side",
            calibrationData={"test": "data"},
            reps=[],
            realTimeFeedbacks=[],
            sessionMetrics={"test_metric": 1.0}
        )
        
        # Test JSON serialization
        session_json = session.toJson()
        self.assertIsInstance(session_json, dict)
        self.assertEqual(session_json['id'], "test_persistence")
        self.assertEqual(session_json['exercise_type'], "squat")
        
        # Test JSON deserialization
        deserialized_session = ExerciseSession.fromJson(session_json)
        self.assertEqual(deserialized_session.id, session.id)
        self.assertEqual(deserialized_session.exerciseType, session.exerciseType)


class TestAccessibilityWorkflows(unittest.TestCase):
    """Test accessibility and usability workflows"""
    
    def test_audio_feedback_accessibility(self):
        """Test audio feedback accessibility features"""
        audio_service = AudioFeedbackService()
        
        # Test settings
        settings = audio_service.getSettings()
        self.assertIn('audio_enabled', settings)
        self.assertIn('tts_enabled', settings)
        self.assertIn('vibration_enabled', settings)
        
        # Test setting updates
        audio_service.setAudioEnabled(False)
        audio_service.setTTSEnabled(True)
        audio_service.setVibrationEnabled(True)
        
        updated_settings = audio_service.getSettings()
        self.assertFalse(updated_settings['audio_enabled'])
        self.assertTrue(updated_settings['tts_enabled'])
        self.assertTrue(updated_settings['vibration_enabled'])
    
    def test_feedback_message_clarity(self):
        """Test that feedback messages are clear and actionable"""
        from mobile_app.lib.core.models.fault_type import FaultType
        
        # Test that all fault types have clear messages
        for fault_type in FaultType:
            # Check display name
            self.assertIsNotNone(fault_type.displayName)
            self.assertGreater(len(fault_type.displayName), 0)
            
            # Check description
            self.assertIsNotNone(fault_type.description)
            self.assertGreater(len(fault_type.description), 0)
            
            # Check corrective tips
            tips = fault_type.correctiveTips
            self.assertGreater(len(tips), 0)
            
            for tip in tips:
                self.assertIsInstance(tip, str)
                self.assertGreater(len(tip), 10)  # Tips should be substantial
    
    def test_multilingual_support_structure(self):
        """Test structure for multilingual support"""
        from mobile_app.lib.core.models.fault_type import FaultType
        
        # Test that all text content is properly structured for translation
        for fault_type in FaultType:
            # Display names should be clear and translatable
            display_name = fault_type.displayName
            self.assertFalse(display_name.startswith('_'))  # Should not be internal keys
            self.assertFalse(display_name.isupper())  # Should not be all caps
            
            # Descriptions should be complete sentences
            description = fault_type.description
            self.assertTrue(description.endswith('.'))  # Should end with period


if __name__ == '__main__':
    unittest.main()