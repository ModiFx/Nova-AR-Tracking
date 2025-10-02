"""
Unit tests for pose preprocessing service
"""

import unittest
from datetime import datetime
from mobile_app.lib.core.services.pose_preprocessing_service import PosePreprocessingService
from mobile_app.lib.core.models.pose_result import PoseResult
from mobile_app.lib.core.models.pose_keypoint import PoseKeypoint


class TestPosePreprocessingService(unittest.TestCase):
    
    def setUp(self):
        self.service = PosePreprocessingService()
        
    def tearDown(self):
        self.service.dispose()
    
    def test_normalize_pose(self):
        """Test pose normalization by shoulder width"""
        # Create test pose with known shoulder width
        keypoints = [
            PoseKeypoint(id=0, x=0.4, y=0.2, confidence=0.9, name='left_shoulder'),
            PoseKeypoint(id=1, x=0.6, y=0.2, confidence=0.9, name='right_shoulder'),
            PoseKeypoint(id=2, x=0.5, y=0.1, confidence=0.8, name='nose'),
        ]
        
        pose = PoseResult(
            keypoints=keypoints,
            confidence=0.85,
            timestamp=datetime.now()
        )
        
        normalized = self.service.normalizePose(pose)
        
        # Shoulder width should be normalized to 1.0
        left_shoulder = normalized.getKeypointByName('left_shoulder')
        right_shoulder = normalized.getKeypointByName('right_shoulder')
        
        expected_shoulder_width = 1.0
        actual_shoulder_width = normalized.getDistanceBetweenKeypoints('left_shoulder', 'right_shoulder')
        
        self.assertAlmostEqual(actual_shoulder_width, expected_shoulder_width, places=2)
    
    def test_smooth_pose(self):
        """Test pose smoothing with one-euro filter"""
        # Create test pose
        keypoints = [
            PoseKeypoint(id=0, x=0.5, y=0.5, confidence=0.9, name='nose'),
            PoseKeypoint(id=1, x=0.4, y=0.4, confidence=0.9, name='left_shoulder'),
        ]
        
        pose = PoseResult(
            keypoints=keypoints,
            confidence=0.9,
            timestamp=datetime.now()
        )
        
        smoothed = self.service.smoothPose(pose)
        
        # Smoothed pose should have same structure
        self.assertEqual(len(smoothed.keypoints), len(pose.keypoints))
        self.assertEqual(smoothed.confidence, pose.confidence)
    
    def test_detect_mirroring(self):
        """Test mirror detection and correction"""
        # Create mirrored pose (left shoulder to the right of right shoulder)
        keypoints = [
            PoseKeypoint(id=0, x=0.6, y=0.2, confidence=0.9, name='left_shoulder'),  # Should be left but positioned right
            PoseKeypoint(id=1, x=0.4, y=0.2, confidence=0.9, name='right_shoulder'),  # Should be right but positioned left
        ]
        
        pose = PoseResult(
            keypoints=keypoints,
            confidence=0.9,
            timestamp=datetime.now()
        )
        
        corrected = self.service.detectAndCorrectMirroring(pose)
        
        # After correction, left shoulder should be to the left of right shoulder
        left_shoulder = corrected.getKeypointByName('left_shoulder')
        right_shoulder = corrected.getKeypointByName('right_shoulder')
        
        self.assertLess(left_shoulder.x, right_shoulder.x)
    
    def test_interpolate_occlusions(self):
        """Test occlusion interpolation"""
        # Create poses with some missing keypoints
        poses = []
        
        # First pose - all keypoints present
        keypoints1 = [
            PoseKeypoint(id=0, x=0.5, y=0.5, confidence=0.9, name='nose'),
            PoseKeypoint(id=1, x=0.4, y=0.4, confidence=0.9, name='left_shoulder'),
        ]
        poses.append(PoseResult(keypoints=keypoints1, confidence=0.9, timestamp=datetime.now()))
        
        # Second pose - missing nose
        keypoints2 = [
            PoseKeypoint(id=0, x=0.5, y=0.5, confidence=0.2, name='nose'),  # Low confidence
            PoseKeypoint(id=1, x=0.4, y=0.4, confidence=0.9, name='left_shoulder'),
        ]
        poses.append(PoseResult(keypoints=keypoints2, confidence=0.9, timestamp=datetime.now()))
        
        # Third pose - all keypoints present
        keypoints3 = [
            PoseKeypoint(id=0, x=0.5, y=0.5, confidence=0.9, name='nose'),
            PoseKeypoint(id=1, x=0.4, y=0.4, confidence=0.9, name='left_shoulder'),
        ]
        poses.append(PoseResult(keypoints=keypoints3, confidence=0.9, timestamp=datetime.now()))
        
        interpolated = self.service.interpolateOcclusions(poses)
        
        # Should have same number of poses
        self.assertEqual(len(interpolated), len(poses))
        
        # Middle pose should have interpolated nose keypoint
        middle_pose = interpolated[1]
        nose_keypoint = middle_pose.getKeypointByName('nose')
        self.assertGreater(nose_keypoint.confidence, 0.5)  # Should have reasonable confidence
    
    def test_process_pose_sequence(self):
        """Test full pose sequence processing"""
        # Create test pose sequence
        poses = []
        for i in range(3):
            keypoints = [
                PoseKeypoint(id=0, x=0.5 + i*0.01, y=0.5, confidence=0.9, name='nose'),
                PoseKeypoint(id=1, x=0.4, y=0.4, confidence=0.9, name='left_shoulder'),
                PoseKeypoint(id=2, x=0.6, y=0.4, confidence=0.9, name='right_shoulder'),
            ]
            poses.append(PoseResult(
                keypoints=keypoints,
                confidence=0.9,
                timestamp=datetime.now()
            ))
        
        processed = self.service.processPoseSequence(poses)
        
        # Should have same number of poses
        self.assertEqual(len(processed), len(poses))
        
        # Each pose should be processed
        for pose in processed:
            self.assertIsInstance(pose, PoseResult)
            self.assertGreater(len(pose.keypoints), 0)


class TestOneEuroFilter(unittest.TestCase):
    
    def test_filter_initialization(self):
        """Test one-euro filter initialization"""
        from mobile_app.lib.core.services.pose_preprocessing_service import OneEuroFilter
        
        filter_obj = OneEuroFilter(minCutoff=1.0, beta=0.007, derivativeCutoff=1.0)
        
        # First value should be returned as-is
        result = filter_obj.filter(0.5, datetime.now())
        self.assertEqual(result, 0.5)
    
    def test_filter_smoothing(self):
        """Test that filter smooths noisy data"""
        from mobile_app.lib.core.services.pose_preprocessing_service import OneEuroFilter
        
        filter_obj = OneEuroFilter(minCutoff=1.0, beta=0.007, derivativeCutoff=1.0)
        
        # Add some noise to a stable value
        base_time = datetime.now()
        noisy_values = [0.5, 0.52, 0.48, 0.51, 0.49, 0.5]
        
        results = []
        for i, value in enumerate(noisy_values):
            timestamp = base_time.replace(microsecond=i * 100000)
            result = filter_obj.filter(value, timestamp)
            results.append(result)
        
        # Results should be smoother than input
        input_variance = sum((x - 0.5)**2 for x in noisy_values) / len(noisy_values)
        output_variance = sum((x - 0.5)**2 for x in results) / len(results)
        
        self.assertLess(output_variance, input_variance)


if __name__ == '__main__':
    unittest.main()