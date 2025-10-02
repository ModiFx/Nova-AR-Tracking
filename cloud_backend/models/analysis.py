"""
Database models for analysis and pose data
"""

from sqlalchemy import Column, Integer, String, DateTime, Float, Text, Boolean, JSON, ForeignKey
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import relationship
from datetime import datetime
from typing import List, Dict, Any, Optional

Base = declarative_base()


class AnalysisRequest(Base):
    """Analysis request model"""
    __tablename__ = "analysis_requests"
    
    id = Column(String, primary_key=True)
    exercise_type = Column(String, nullable=False)
    user_id = Column(String, nullable=True)
    status = Column(String, default="pending")  # pending, processing, completed, failed
    created_at = Column(DateTime, default=datetime.utcnow)
    completed_at = Column(DateTime, nullable=True)
    
    # Pose sequence data
    pose_sequence = Column(JSON, nullable=False)
    calibration_data = Column(JSON, nullable=False)
    session_metadata = Column(JSON, nullable=False)
    
    # Results
    results = relationship("AnalysisResult", back_populates="request", uselist=False)
    
    def __repr__(self):
        return f"<AnalysisRequest(id={self.id}, exercise_type={self.exercise_type}, status={self.status})>"


class AnalysisResult(Base):
    """Analysis result model"""
    __tablename__ = "analysis_results"
    
    id = Column(String, primary_key=True)
    request_id = Column(String, ForeignKey("analysis_requests.id"), nullable=False)
    model_version = Column(String, nullable=False)
    
    # Analysis results
    detailed_results = Column(JSON, nullable=False)
    confidence_scores = Column(JSON, nullable=False)
    recommendations = Column(JSON, nullable=True)
    
    # Performance metrics
    processing_time_ms = Column(Integer, nullable=False)
    accuracy_score = Column(Float, nullable=True)
    
    created_at = Column(DateTime, default=datetime.utcnow)
    
    # Relationships
    request = relationship("AnalysisRequest", back_populates="results")
    
    def __repr__(self):
        return f"<AnalysisResult(id={self.id}, request_id={self.request_id}, model_version={self.model_version})>"


class PoseSequence(Base):
    """Individual pose in a sequence"""
    __tablename__ = "pose_sequences"
    
    id = Column(String, primary_key=True)
    analysis_request_id = Column(String, ForeignKey("analysis_requests.id"), nullable=False)
    sequence_index = Column(Integer, nullable=False)
    timestamp = Column(DateTime, nullable=False)
    
    # Pose data
    keypoints = Column(JSON, nullable=False)
    confidence = Column(Float, nullable=False)
    features = Column(JSON, nullable=True)
    
    # Relationships
    analysis_request = relationship("AnalysisRequest")
    
    def __repr__(self):
        return f"<PoseSequence(id={self.id}, sequence_index={self.sequence_index})>"


class ModelVersion(Base):
    """Model version tracking"""
    __tablename__ = "model_versions"
    
    id = Column(String, primary_key=True)
    version = Column(String, nullable=False)
    exercise_type = Column(String, nullable=False)
    model_type = Column(String, nullable=False)  # pose, classifier, etc.
    
    # Model metadata
    accuracy_score = Column(Float, nullable=False)
    precision_score = Column(Float, nullable=True)
    recall_score = Column(Float, nullable=True)
    f1_score = Column(Float, nullable=True)
    
    # Deployment info
    is_active = Column(Boolean, default=False)
    release_date = Column(DateTime, default=datetime.utcnow)
    download_url = Column(String, nullable=True)
    
    # Model files
    model_path = Column(String, nullable=False)
    config_path = Column(String, nullable=True)
    
    def __repr__(self):
        return f"<ModelVersion(version={self.version}, exercise_type={self.exercise_type}, is_active={self.is_active})>"


class UserFeedback(Base):
    """User feedback on analysis results"""
    __tablename__ = "user_feedback"
    
    id = Column(String, primary_key=True)
    analysis_id = Column(String, ForeignKey("analysis_results.id"), nullable=False)
    user_id = Column(String, nullable=True)
    
    # Feedback data
    rating = Column(Integer, nullable=False)  # 1-5 scale
    feedback_text = Column(Text, nullable=True)
    corrections_made = Column(JSON, nullable=True)
    
    created_at = Column(DateTime, default=datetime.utcnow)
    
    # Relationships
    analysis_result = relationship("AnalysisResult")
    
    def __repr__(self):
        return f"<UserFeedback(id={self.id}, analysis_id={self.analysis_id}, rating={self.rating})>"


class TrainingJob(Base):
    """Model training job tracking"""
    __tablename__ = "training_jobs"
    
    id = Column(String, primary_key=True)
    exercise_type = Column(String, nullable=False)
    model_type = Column(String, nullable=False)
    
    # Training configuration
    config = Column(JSON, nullable=False)
    dataset_size = Column(Integer, nullable=False)
    
    # Status tracking
    status = Column(String, default="pending")  # pending, running, completed, failed
    progress = Column(Float, default=0.0)
    
    # Results
    final_accuracy = Column(Float, nullable=True)
    training_logs = Column(Text, nullable=True)
    model_version = Column(String, nullable=True)
    
    # Timestamps
    created_at = Column(DateTime, default=datetime.utcnow)
    started_at = Column(DateTime, nullable=True)
    completed_at = Column(DateTime, nullable=True)
    
    def __repr__(self):
        return f"<TrainingJob(id={self.id}, exercise_type={self.exercise_type}, status={self.status})>"


class AnnotationSession(Base):
    """Expert annotation session"""
    __tablename__ = "annotation_sessions"
    
    id = Column(String, primary_key=True)
    annotator_id = Column(String, nullable=False)
    exercise_type = Column(String, nullable=False)
    
    # Session data
    video_path = Column(String, nullable=True)
    pose_sequence = Column(JSON, nullable=False)
    
    # Annotations
    rep_boundaries = Column(JSON, nullable=True)
    fault_annotations = Column(JSON, nullable=False)
    severity_scores = Column(JSON, nullable=False)
    notes = Column(Text, nullable=True)
    
    # Status
    status = Column(String, default="in_progress")  # in_progress, completed, reviewed
    confidence = Column(Float, nullable=True)
    
    # Timestamps
    created_at = Column(DateTime, default=datetime.utcnow)
    completed_at = Column(DateTime, nullable=True)
    
    def __repr__(self):
        return f"<AnnotationSession(id={self.id}, exercise_type={self.exercise_type}, status={self.status})>"


# Pydantic models for API
class PoseKeypointModel:
    """Pose keypoint model for API"""
    def __init__(self, id: int, x: float, y: float, confidence: float, name: str):
        self.id = id
        self.x = x
        self.y = y
        self.confidence = confidence
        self.name = name


class PoseSequenceModel:
    """Pose sequence model for API"""
    def __init__(self, keypoints: List[Dict[str, Any]], confidence: float, timestamp: str):
        self.keypoints = keypoints
        self.confidence = confidence
        self.timestamp = timestamp


class AnalysisRequestModel:
    """Analysis request model for API"""
    def __init__(
        self,
        exercise_type: str,
        pose_sequence: List[PoseSequence],
        calibration_data: Dict[str, Any],
        session_metadata: Dict[str, Any],
        user_id: Optional[str] = None
    ):
        self.exercise_type = exercise_type
        self.pose_sequence = pose_sequence
        self.calibration_data = calibration_data
        self.session_metadata = session_metadata
        self.user_id = user_id


class AnalysisResultModel:
    """Analysis result model for API"""
    def __init__(
        self,
        status: str,
        detailed_results: Dict[str, Any],
        confidence_scores: Dict[str, float],
        recommendations: Optional[List[str]] = None,
        model_version: str = "1.0.0"
    ):
        self.status = status
        self.detailed_results = detailed_results
        self.confidence_scores = confidence_scores
        self.recommendations = recommendations
        self.model_version = model_version