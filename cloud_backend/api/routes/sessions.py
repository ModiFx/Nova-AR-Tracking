"""
Exercise session API routes
"""

from typing import List, Optional
from fastapi import APIRouter, HTTPException, Depends
from pydantic import BaseModel
from sqlalchemy.orm import Session

from core.database import get_db
from services.session_service import SessionService

router = APIRouter()


class SessionModel(BaseModel):
    """Exercise session model"""
    id: str
    exercise_type: str
    start_time: str
    end_time: Optional[str] = None
    duration_minutes: int
    total_reps: int
    overall_score: float
    feedback_count: int


class SessionSummaryModel(BaseModel):
    """Session summary model"""
    total_sessions: int
    total_reps: int
    average_score: float
    improvement_trend: float
    most_common_faults: List[dict]
    recent_sessions: List[SessionModel]


@router.post("/create")
async def create_session(
    exercise_type: str,
    user_id: Optional[str] = None,
    db: Session = Depends(get_db),
    session_service: SessionService = Depends()
):
    """
    Create a new exercise session
    """
    try:
        session = await session_service.create_session(
            exercise_type=exercise_type,
            user_id=user_id
        )
        
        return {
            "session_id": session.id,
            "message": "Session created successfully"
        }
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/{session_id}", response_model=SessionModel)
async def get_session(
    session_id: str,
    db: Session = Depends(get_db),
    session_service: SessionService = Depends()
):
    """
    Get session details
    """
    try:
        session = await session_service.get_session(session_id)
        
        if not session:
            raise HTTPException(status_code=404, detail="Session not found")
        
        return SessionModel(
            id=session.id,
            exercise_type=session.exercise_type,
            start_time=session.start_time.isoformat(),
            end_time=session.end_time.isoformat() if session.end_time else None,
            duration_minutes=session.duration_minutes,
            total_reps=session.total_reps,
            overall_score=session.overall_score,
            feedback_count=session.feedback_count
        )
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.put("/{session_id}/complete")
async def complete_session(
    session_id: str,
    session_data: dict,
    db: Session = Depends(get_db),
    session_service: SessionService = Depends()
):
    """
    Complete a session with final data
    """
    try:
        await session_service.complete_session(session_id, session_data)
        return {"message": "Session completed successfully"}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/{session_id}/reps")
async def get_session_reps(
    session_id: str,
    db: Session = Depends(get_db),
    session_service: SessionService = Depends()
):
    """
    Get all reps from a session
    """
    try:
        reps = await session_service.get_session_reps(session_id)
        return {"reps": reps}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/{session_id}/feedback")
async def get_session_feedback(
    session_id: str,
    db: Session = Depends(get_db),
    session_service: SessionService = Depends()
):
    """
    Get all feedback from a session
    """
    try:
        feedback = await session_service.get_session_feedback(session_id)
        return {"feedback": feedback}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/user/{user_id}/summary", response_model=SessionSummaryModel)
async def get_user_session_summary(
    user_id: str,
    days: int = 30,
    db: Session = Depends(get_db),
    session_service: SessionService = Depends()
):
    """
    Get summary of user's sessions
    """
    try:
        summary = await session_service.get_user_session_summary(user_id, days)
        
        return SessionSummaryModel(
            total_sessions=summary["total_sessions"],
            total_reps=summary["total_reps"],
            average_score=summary["average_score"],
            improvement_trend=summary["improvement_trend"],
            most_common_faults=summary["most_common_faults"],
            recent_sessions=[
                SessionModel(
                    id=s["id"],
                    exercise_type=s["exercise_type"],
                    start_time=s["start_time"],
                    end_time=s["end_time"],
                    duration_minutes=s["duration_minutes"],
                    total_reps=s["total_reps"],
                    overall_score=s["overall_score"],
                    feedback_count=s["feedback_count"]
                )
                for s in summary["recent_sessions"]
            ]
        )
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/user/{user_id}/progress")
async def get_user_progress(
    user_id: str,
    exercise_type: Optional[str] = None,
    days: int = 90,
    db: Session = Depends(get_db),
    session_service: SessionService = Depends()
):
    """
    Get user's progress over time
    """
    try:
        progress = await session_service.get_user_progress(
            user_id, exercise_type=exercise_type, days=days
        )
        return {"progress": progress}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.delete("/{session_id}")
async def delete_session(
    session_id: str,
    db: Session = Depends(get_db),
    session_service: SessionService = Depends()
):
    """
    Delete a session and all associated data
    """
    try:
        await session_service.delete_session(session_id)
        return {"message": "Session deleted successfully"}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))