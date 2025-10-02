"""
Model management API routes
"""

from typing import List, Optional
from fastapi import APIRouter, HTTPException, Depends
from pydantic import BaseModel
from sqlalchemy.orm import Session

from core.database import get_db
from services.model_service import ModelService

router = APIRouter()


class ModelVersionModel(BaseModel):
    """Model version information"""
    version: str
    exercise_type: str
    model_type: str
    accuracy_score: float
    release_date: str
    is_active: bool
    download_url: Optional[str] = None


class ModelUpdateModel(BaseModel):
    """Model update request"""
    version: str
    exercise_type: str
    force_update: bool = False


@router.get("/versions", response_model=List[ModelVersionModel])
async def get_model_versions(
    exercise_type: Optional[str] = None,
    model_type: Optional[str] = None,
    db: Session = Depends(get_db),
    model_service: ModelService = Depends()
):
    """
    Get available model versions
    """
    try:
        versions = await model_service.get_model_versions(
            exercise_type=exercise_type,
            model_type=model_type
        )
        
        return [
            ModelVersionModel(
                version=v.version,
                exercise_type=v.exercise_type,
                model_type=v.model_type,
                accuracy_score=v.accuracy_score,
                release_date=v.release_date.isoformat(),
                is_active=v.is_active,
                download_url=v.download_url
            )
            for v in versions
        ]
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/latest/{exercise_type}")
async def get_latest_model(
    exercise_type: str,
    model_type: str = "classifier",
    db: Session = Depends(get_db),
    model_service: ModelService = Depends()
):
    """
    Get the latest model version for an exercise type
    """
    try:
        model = await model_service.get_latest_model(exercise_type, model_type)
        
        if not model:
            raise HTTPException(
                status_code=404,
                detail=f"No model found for exercise type: {exercise_type}"
            )
        
        return ModelVersionModel(
            version=model.version,
            exercise_type=model.exercise_type,
            model_type=model.model_type,
            accuracy_score=model.accuracy_score,
            release_date=model.release_date.isoformat(),
            is_active=model.is_active,
            download_url=model.download_url
        )
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/check-updates")
async def check_model_updates(
    current_versions: dict,
    db: Session = Depends(get_db),
    model_service: ModelService = Depends()
):
    """
    Check for model updates based on current client versions
    """
    try:
        updates = await model_service.check_for_updates(current_versions)
        return {"updates_available": updates}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/download/{model_id}")
async def download_model(
    model_id: str,
    db: Session = Depends(get_db),
    model_service: ModelService = Depends()
):
    """
    Get download URL for a specific model
    """
    try:
        download_info = await model_service.get_download_url(model_id)
        
        if not download_info:
            raise HTTPException(status_code=404, detail="Model not found")
        
        return download_info
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/performance/{exercise_type}")
async def get_model_performance(
    exercise_type: str,
    db: Session = Depends(get_db),
    model_service: ModelService = Depends()
):
    """
    Get performance metrics for models of an exercise type
    """
    try:
        performance = await model_service.get_model_performance(exercise_type)
        return performance
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/validate")
async def validate_model(
    model_data: dict,
    db: Session = Depends(get_db),
    model_service: ModelService = Depends()
):
    """
    Validate a model before deployment
    """
    try:
        validation_result = await model_service.validate_model(model_data)
        return validation_result
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/deploy")
async def deploy_model(
    model_version: str,
    exercise_type: str,
    db: Session = Depends(get_db),
    model_service: ModelService = Depends()
):
    """
    Deploy a new model version
    """
    try:
        deployment_result = await model_service.deploy_model(
            model_version, exercise_type
        )
        return deployment_result
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/training/status")
async def get_training_status(
    db: Session = Depends(get_db),
    model_service: ModelService = Depends()
):
    """
    Get status of ongoing model training
    """
    try:
        training_status = await model_service.get_training_status()
        return training_status
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/training/start")
async def start_training(
    training_config: dict,
    db: Session = Depends(get_db),
    model_service: ModelService = Depends()
):
    """
    Start a new model training job
    """
    try:
        job_id = await model_service.start_training(training_config)
        return {"job_id": job_id, "status": "started"}
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))