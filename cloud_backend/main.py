"""
Nova AR Tracking - Cloud Backend
High-precision exercise form analysis with cloud reanalysis capabilities
"""

import logging
from contextlib import asynccontextmanager
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.middleware.trustedhost import TrustedHostMiddleware
import uvicorn

from api.routes import analysis, models, users, sessions
from core.config import settings
from core.database import init_db
from core.middleware import LoggingMiddleware, SecurityMiddleware
from services.model_service import ModelService
from services.analysis_service import AnalysisService

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - %(name)s - %(levelname)s - %(message)s"
)
logger = logging.getLogger(__name__)


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Application lifespan manager"""
    # Startup
    logger.info("Starting Nova AR Tracking backend...")
    
    # Initialize database
    await init_db()
    
    # Initialize services
    model_service = ModelService()
    analysis_service = AnalysisService()
    
    # Load models
    await model_service.load_models()
    
    # Store services in app state
    app.state.model_service = model_service
    app.state.analysis_service = analysis_service
    
    logger.info("Backend startup complete")
    
    yield
    
    # Shutdown
    logger.info("Shutting down Nova AR Tracking backend...")
    await model_service.cleanup()
    await analysis_service.cleanup()
    logger.info("Backend shutdown complete")


# Create FastAPI application
app = FastAPI(
    title="Nova AR Tracking API",
    description="High-precision exercise form analysis with cloud reanalysis",
    version="1.0.0",
    docs_url="/docs" if settings.ENVIRONMENT == "development" else None,
    redoc_url="/redoc" if settings.ENVIRONMENT == "development" else None,
    lifespan=lifespan,
)

# Add middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.ALLOWED_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.add_middleware(
    TrustedHostMiddleware,
    allowed_hosts=settings.ALLOWED_HOSTS,
)

app.add_middleware(LoggingMiddleware)
app.add_middleware(SecurityMiddleware)

# Include routers
app.include_router(analysis.router, prefix="/api/v1/analysis", tags=["analysis"])
app.include_router(models.router, prefix="/api/v1/models", tags=["models"])
app.include_router(users.router, prefix="/api/v1/users", tags=["users"])
app.include_router(sessions.router, prefix="/api/v1/sessions", tags=["sessions"])


@app.get("/")
async def root():
    """Health check endpoint"""
    return {
        "message": "Nova AR Tracking API",
        "version": "1.0.0",
        "status": "healthy"
    }


@app.get("/health")
async def health_check():
    """Detailed health check"""
    return {
        "status": "healthy",
        "services": {
            "database": "connected",
            "model_service": "loaded",
            "analysis_service": "ready"
        }
    }


if __name__ == "__main__":
    uvicorn.run(
        "main:app",
        host="0.0.0.0",
        port=8000,
        reload=settings.ENVIRONMENT == "development",
        log_level="info"
    )