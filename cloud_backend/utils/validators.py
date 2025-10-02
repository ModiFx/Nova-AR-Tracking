"""
Validation utilities for API endpoints
"""

import re
from typing import Any, Dict, List, Optional
from datetime import datetime


def validate_exercise_type(exercise_type: str) -> bool:
    """Validate exercise type"""
    valid_types = [
        "squat", "hip_hinge", "pushup", "plank", 
        "glute_bridge", "dead_bug", "shoulder_rotation"
    ]
    return exercise_type in valid_types


def validate_model_version(version: str) -> bool:
    """Validate model version format (semantic versioning)"""
    pattern = r'^\d+\.\d+\.\d+$'
    return bool(re.match(pattern, version))


def validate_pose_sequence(pose_sequence: List[Dict[str, Any]]) -> bool:
    """Validate pose sequence data"""
    if not pose_sequence:
        return False
    
    for pose in pose_sequence:
        if not isinstance(pose, dict):
            return False
        
        required_fields = ["keypoints", "confidence", "timestamp"]
        if not all(field in pose for field in required_fields):
            return False
        
        # Validate keypoints
        keypoints = pose.get("keypoints", [])
        if not isinstance(keypoints, list) or len(keypoints) != 17:
            return False
        
        # Validate confidence
        confidence = pose.get("confidence", 0)
        if not isinstance(confidence, (int, float)) or not 0 <= confidence <= 1:
            return False
    
    return True


def validate_calibration_data(calibration_data: Dict[str, Any]) -> bool:
    """Validate calibration data"""
    required_fields = ["shoulder_width", "hip_height", "camera_preset"]
    return all(field in calibration_data for field in required_fields)


def validate_session_metadata(metadata: Dict[str, Any]) -> bool:
    """Validate session metadata"""
    required_fields = ["device_model", "app_version", "camera_resolution"]
    return all(field in metadata for field in required_fields)


def validate_user_id(user_id: Optional[str]) -> bool:
    """Validate user ID format"""
    if user_id is None:
        return True
    
    # UUID format validation
    uuid_pattern = r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    return bool(re.match(uuid_pattern, user_id.lower()))


def validate_feedback_data(feedback: Dict[str, Any]) -> bool:
    """Validate user feedback data"""
    required_fields = ["rating", "feedback_text"]
    
    if not all(field in feedback for field in required_fields):
        return False
    
    # Validate rating (1-5 scale)
    rating = feedback.get("rating", 0)
    if not isinstance(rating, int) or not 1 <= rating <= 5:
        return False
    
    # Validate feedback text
    feedback_text = feedback.get("feedback_text", "")
    if not isinstance(feedback_text, str) or len(feedback_text) > 1000:
        return False
    
    return True


def validate_training_config(config: Dict[str, Any]) -> bool:
    """Validate training configuration"""
    required_fields = ["exercise_type", "dataset_path", "model_type"]
    
    if not all(field in config for field in required_fields):
        return False
    
    # Validate exercise type
    if not validate_exercise_type(config.get("exercise_type", "")):
        return False
    
    # Validate model type
    valid_model_types = ["pose", "classifier", "ensemble"]
    if config.get("model_type") not in valid_model_types:
        return False
    
    return True


def sanitize_string(value: str, max_length: int = 255) -> str:
    """Sanitize string input"""
    if not isinstance(value, str):
        return ""
    
    # Remove potentially dangerous characters
    sanitized = re.sub(r'[<>"\']', '', value)
    
    # Truncate if too long
    if len(sanitized) > max_length:
        sanitized = sanitized[:max_length]
    
    return sanitized.strip()


def validate_timestamp(timestamp_str: str) -> bool:
    """Validate ISO timestamp format"""
    try:
        datetime.fromisoformat(timestamp_str.replace('Z', '+00:00'))
        return True
    except ValueError:
        return False


def validate_coordinates(x: float, y: float) -> bool:
    """Validate coordinate values (should be between 0 and 1)"""
    return 0 <= x <= 1 and 0 <= y <= 1


def validate_confidence_score(confidence: float) -> bool:
    """Validate confidence score (should be between 0 and 1)"""
    return 0 <= confidence <= 1


def validate_severity_level(severity: int) -> bool:
    """Validate severity level (1=minor, 2=major, 3=critical)"""
    return severity in [1, 2, 3]


def validate_fault_type(fault_type: str) -> bool:
    """Validate fault type"""
    valid_faults = [
        "squat_shallow", "knee_valgus", "knee_varus", "back_rounding",
        "nose_over_toes", "heel_lift", "asymmetrical_squat",
        "hip_hinge_insufficient", "back_rounding_hinge", "knee_flexion_excessive",
        "hip_shift", "pushup_incomplete", "back_sagging", "head_dropping",
        "hand_position", "elbow_flare", "plank_sagging", "plank_rounding",
        "head_position", "hip_height", "bridge_incomplete", "hip_drop",
        "knee_collapse", "dead_bug_rib_flare", "dead_bug_hip_shift",
        "dead_bug_incomplete", "shoulder_rotation_incomplete",
        "shoulder_compensation", "shoulder_range"
    ]
    return fault_type in valid_faults