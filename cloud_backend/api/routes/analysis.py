"""
Analysis API routes for cloud reanalysis and model improvement
"""

from typing import List, Optional
from fastapi import APIRouter, HTTPException, Depends, BackgroundTasks
from pydantic import BaseModel
from sqlalchemy.orm import Session

from core.database import get_db
from models.analysis import AnalysisRequest, AnalysisResult, PoseSequence
from services.analysis_service import AnalysisService

router = APIRouter()


class AnalysisRequestModel(BaseModel):
    """Request model for pose sequence analysis"""
    exercise_type: str
    pose_sequence: List[dict]
    calibration_data: dict
    session_metadata: dict
    user_id: Optional[str] = None
    consent_given: bool = False


class AnalysisResponseModel(BaseModel):
    """Response model for analysis results"""
    analysis_id: str
    status: str
    results: Optional[dict] = None
    confidence_scores: Optional[dict] = None
    recommendations: Optional[List[str]] = None
    model_version: str


@router.post("/reanalyze", response_model=AnalysisResponseModel)
async def reanalyze_pose_sequence(
    request: AnalysisRequestModel,
    background_tasks: BackgroundTasks,
    db: Session = Depends(get_db),
    analysis_service: AnalysisService = Depends()
):
    """
    Submit pose sequence for cloud reanalysis with advanced models
    """
    try:
        # Validate consent for data processing
        if not request.consent_given:
            raise HTTPException(
                status_code=403,
                detail="User consent required for cloud analysis"
            )
        
        # Create analysis request
        analysis_request = AnalysisRequest(
            exercise_type=request.exercise_type,
            pose_sequence=[PoseSequence(**pose) for pose in request.pose_sequence],
            calibration_data=request.calibration_data,
            session_metadata=request.session_metadata,
            user_id=request.user_id
        )
        
        # Queue analysis in background
        analysis_id = await analysis_service.queue_analysis(analysis_request)
        
        # Start background processing
        background_tasks.add_task(
            analysis_service.process_analysis,
            analysis_id
        )
        
        return AnalysisResponseModel(
            analysis_id=analysis_id,
            status="queued",
            model_version=analysis_service.get_current_model_version()
        )
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/results/{analysis_id}", response_model=AnalysisResponseModel)
async def get_analysis_results(
    analysis_id: str,
    db: Session = Depends(get_db),
    analysis_service: AnalysisService = Depends()
):
    """
    Get results for a completed analysis
    """
    try:
        result = await analysis_service.get_analysis_result(analysis_id)
        
        if not result:
            raise HTTPException(status_code=404, detail="Analysis not found")
        
        return AnalysisResponseModel(
            analysis_id=analysis_id,
            status=result.status,
            results=result.detailed_results,
            confidence_scores=result.confidence_scores,
            recommendations=result.recommendations,
            model_version=result.model_version
        )
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/status/{analysis_id}")
async def get_analysis_status(
    analysis_id: str,
    db: Session = Depends(get_db),
    analysis_service: AnalysisService = Depends()
):
    """
    Check the status of an analysis request
    """
    try:
        status = await analysis_service.get_analysis_status(analysis_id)
        
        if not status:
            raise HTTPException(status_code=404, detail="Analysis not found")
        
        return {"analysis_id": analysis_id, "status": status}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/batch")
async def batch_analyze(
    requests: List[AnalysisRequestModel],
    background_tasks: BackgroundTasks,
    db: Session = Depends(get_db),
    analysis_service: AnalysisService = Depends()
):
    """
    Submit multiple pose sequences for batch analysis
    """
    try:
        analysis_ids = []
        
        for request in requests:
            if not request.consent_given:
                continue  # Skip requests without consent
            
            analysis_request = AnalysisRequest(
                exercise_type=request.exercise_type,
                pose_sequence=[PoseSequence(**pose) for pose in request.pose_sequence],
                calibration_data=request.calibration_data,
                session_metadata=request.session_metadata,
                user_id=request.user_id
            )
            
            analysis_id = await analysis_service.queue_analysis(analysis_request)
            analysis_ids.append(analysis_id)
            
            background_tasks.add_task(
                analysis_service.process_analysis,
                analysis_id
            )
        
        return {
            "queued_analyses": len(analysis_ids),
            "analysis_ids": analysis_ids
        }
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/models/versions")
async def get_available_model_versions():
    """
    Get list of available model versions for analysis
    """
    try:
        # This would return available model versions
        return {
            "current_version": "1.2.0",
            "available_versions": ["1.0.0", "1.1.0", "1.2.0"],
            "release_notes": {
                "1.2.0": "Improved squat analysis accuracy",
                "1.1.0": "Added plank form detection",
                "1.0.0": "Initial release"
            }
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/feedback")
async def submit_feedback(
    analysis_id: str,
    feedback: dict,
    db: Session = Depends(get_db),
    analysis_service: AnalysisService = Depends()
):
    """
    Submit user feedback on analysis results for model improvement
    """
    try:
        await analysis_service.submit_feedback(analysis_id, feedback)
        return {"message": "Feedback submitted successfully"}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/statistics")
async def get_analysis_statistics(
    db: Session = Depends(get_db),
    analysis_service: AnalysisService = Depends()
):
    """
    Get aggregate statistics about analyses performed
    """
    try:
        stats = await analysis_service.get_analysis_statistics()
        return stats
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))