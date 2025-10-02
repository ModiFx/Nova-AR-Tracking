"""
User management API routes
"""

from typing import List, Optional
from fastapi import APIRouter, HTTPException, Depends
from pydantic import BaseModel
from sqlalchemy.orm import Session

from core.database import get_db
from services.user_service import UserService

router = APIRouter()


class UserModel(BaseModel):
    """User model for API"""
    id: str
    email: Optional[str] = None
    created_at: str
    preferences: dict
    consent_settings: dict


class UserPreferencesModel(BaseModel):
    """User preferences model"""
    feedback_aggressiveness: str = "conservative"
    audio_enabled: bool = True
    vibration_enabled: bool = True
    cloud_analysis_consent: bool = False


class UserConsentModel(BaseModel):
    """User consent settings model"""
    data_collection: bool = False
    cloud_analysis: bool = False
    model_improvement: bool = False
    marketing_communications: bool = False


@router.post("/create")
async def create_user(
    preferences: UserPreferencesModel,
    consent: UserConsentModel,
    db: Session = Depends(get_db),
    user_service: UserService = Depends()
):
    """
    Create a new user account
    """
    try:
        user = await user_service.create_user(
            preferences=preferences.dict(),
            consent_settings=consent.dict()
        )
        
        return {
            "user_id": user.id,
            "message": "User created successfully"
        }
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/{user_id}", response_model=UserModel)
async def get_user(
    user_id: str,
    db: Session = Depends(get_db),
    user_service: UserService = Depends()
):
    """
    Get user information
    """
    try:
        user = await user_service.get_user(user_id)
        
        if not user:
            raise HTTPException(status_code=404, detail="User not found")
        
        return UserModel(
            id=user.id,
            email=user.email,
            created_at=user.created_at.isoformat(),
            preferences=user.preferences,
            consent_settings=user.consent_settings
        )
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.put("/{user_id}/preferences")
async def update_user_preferences(
    user_id: str,
    preferences: UserPreferencesModel,
    db: Session = Depends(get_db),
    user_service: UserService = Depends()
):
    """
    Update user preferences
    """
    try:
        await user_service.update_preferences(user_id, preferences.dict())
        return {"message": "Preferences updated successfully"}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.put("/{user_id}/consent")
async def update_user_consent(
    user_id: str,
    consent: UserConsentModel,
    db: Session = Depends(get_db),
    user_service: UserService = Depends()
):
    """
    Update user consent settings
    """
    try:
        await user_service.update_consent(user_id, consent.dict())
        return {"message": "Consent settings updated successfully"}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/{user_id}/sessions")
async def get_user_sessions(
    user_id: str,
    limit: int = 50,
    offset: int = 0,
    db: Session = Depends(get_db),
    user_service: UserService = Depends()
):
    """
    Get user's exercise sessions
    """
    try:
        sessions = await user_service.get_user_sessions(
            user_id, limit=limit, offset=offset
        )
        return {"sessions": sessions}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/{user_id}/analytics")
async def get_user_analytics(
    user_id: str,
    days: int = 30,
    db: Session = Depends(get_db),
    user_service: UserService = Depends()
):
    """
    Get user analytics and progress data
    """
    try:
        analytics = await user_service.get_user_analytics(user_id, days)
        return analytics
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.delete("/{user_id}")
async def delete_user(
    user_id: str,
    db: Session = Depends(get_db),
    user_service: UserService = Depends()
):
    """
    Delete user account and all associated data
    """
    try:
        await user_service.delete_user(user_id)
        return {"message": "User deleted successfully"}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/{user_id}/export")
async def export_user_data(
    user_id: str,
    db: Session = Depends(get_db),
    user_service: UserService = Depends()
):
    """
    Export all user data for GDPR compliance
    """
    try:
        export_data = await user_service.export_user_data(user_id)
        return {"export_data": export_data}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))