"""
Configuration settings for Nova AR Tracking backend
"""

import os
from typing import List
from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    """Application settings"""
    
    # Environment
    ENVIRONMENT: str = "development"
    DEBUG: bool = True
    
    # API Configuration
    API_V1_STR: str = "/api/v1"
    PROJECT_NAME: str = "Nova AR Tracking"
    VERSION: str = "1.0.0"
    
    # Security
    SECRET_KEY: str = "your-secret-key-here"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60 * 24 * 8  # 8 days
    
    # CORS
    ALLOWED_ORIGINS: List[str] = [
        "http://localhost:3000",
        "http://localhost:8080",
        "http://127.0.0.1:3000",
        "http://127.0.0.1:8080",
    ]
    
    ALLOWED_HOSTS: List[str] = [
        "localhost",
        "127.0.0.1",
    ]
    
    # Database
    DATABASE_URL: str = "postgresql://user:password@localhost/nova_ar_tracking"
    
    # ML Models
    MODEL_CACHE_DIR: str = "./models"
    POSE_MODEL_PATH: str = "./models/movenet_lightning.tflite"
    EXERCISE_CLASSIFIER_PATH: str = "./models/exercise_classifier.tflite"
    
    # Analysis Settings
    MIN_CONFIDENCE_THRESHOLD: float = 0.9
    MAX_REAL_TIME_CORRECTIONS_PER_MINUTE: int = 3
    PERSISTENCE_WINDOW_MS: int = 500
    
    # File Storage
    UPLOAD_DIR: str = "./uploads"
    MAX_FILE_SIZE: int = 10 * 1024 * 1024  # 10MB
    
    # Logging
    LOG_LEVEL: str = "INFO"
    LOG_FORMAT: str = "%(asctime)s - %(name)s - %(levelname)s - %(message)s"
    
    class Config:
        env_file = ".env"
        case_sensitive = True


# Global settings instance
settings = Settings()