# Nova AR Tracking

A conservative, explainable exercise form-feedback system with real-time audio cues and comprehensive analysis.

## Overview

Nova AR Tracking provides high-precision exercise form analysis for bodyweight exercises including squats, push-ups, planks, hip hinges, glute bridges, dead bugs, and shoulder rotations. The system prioritizes on-device inference for real-time latency and privacy, with opt-in cloud reanalysis for deeper diagnostics and model improvement.

## Key Features

### 🎯 **Conservative Real-Time Feedback**
- High-confidence audio cues only for major/critical faults
- Conservative thresholds to preserve user trust
- Rate limiting and cooldown mechanisms
- False positive rate ≤ 5% for real-time cues

### 🏋️ **Supported Exercises**
- **Bodyweight Squat** - Depth, knee alignment, back position analysis
- **Push-up** - Range of motion, back stability, head position
- **Plank** - Hip alignment, core stability, duration tracking
- **Hip Hinge** - Hip flexion patterns, back position
- **Glute Bridge** - Hip extension, stability
- **Dead Bug** - Core stability, rib position
- **Shoulder Rotation** - Range of motion, compensation patterns

### 🧠 **Intelligent Analysis**
- Real-time pose detection with MoveNet/MediaPipe
- Exercise-specific heuristic rules
- Temporal feature analysis for rep-level feedback
- Conservative confidence thresholds (≥90% for real-time feedback)

### 🔊 **Multi-Modal Feedback**
- Audio cues with TTS and pre-recorded messages
- Haptic vibration feedback
- Visual pose overlay with real-time skeleton
- After-session detailed reports

### ☁️ **Cloud Reanalysis (Opt-in)**
- Advanced temporal models for deeper analysis
- Expert annotation tools for model improvement
- Anonymous data collection with explicit consent
- Model updates and performance monitoring

## Architecture

### Mobile App (Flutter)
```
mobile_app/
├── lib/
│   ├── core/
│   │   ├── models/          # Data models and types
│   │   ├── services/        # Core services
│   │   └── config/          # App configuration
│   └── features/
│       ├── camera/          # Camera and pose overlay
│       ├── session/         # Exercise sessions
│       └── onboarding/      # User setup
└── assets/
    ├── models/              # TFLite models
    └── sounds/              # Audio feedback cues
```

### Cloud Backend (FastAPI)
```
cloud_backend/
├── api/routes/              # REST API endpoints
├── models/                  # Database models
├── services/                # Business logic
└── utils/                   # Utilities and validators
```

### Annotation UI
```
annotation_ui/
└── index.html               # Expert labeling interface
```

## Getting Started

### Prerequisites
- Flutter SDK 3.10.0+
- Python 3.8+
- PostgreSQL (for cloud backend)
- Camera permissions on mobile device

### Mobile App Setup

1. **Install dependencies:**
```bash
cd mobile_app
flutter pub get
```

2. **Add TFLite models:**
Place MoveNet Lightning model in `assets/models/movenet_lightning.tflite`

3. **Configure permissions:**
Update `android/app/src/main/AndroidManifest.xml`:
```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
```

4. **Run the app:**
```bash
flutter run
```

### Cloud Backend Setup

1. **Install dependencies:**
```bash
cd cloud_backend
pip install -r requirements.txt
```

2. **Configure environment:**
Create `.env` file:
```env
DATABASE_URL=postgresql://user:password@localhost/nova_ar_tracking
SECRET_KEY=your-secret-key-here
ENVIRONMENT=development
```

3. **Initialize database:**
```bash
python -c "from core.database import init_db; import asyncio; asyncio.run(init_db())"
```

4. **Run the server:**
```bash
python main.py
```

### Annotation UI Setup

1. **Open annotation interface:**
```bash
cd annotation_ui
python -m http.server 8080
```

2. **Access the interface:**
Open `http://localhost:8080` in your browser

## Usage

### User Workflow

1. **Onboarding:**
   - Select exercise type
   - Choose camera position
   - Complete T-pose calibration
   - Set preferences (audio, vibration, cloud consent)

2. **Exercise Session:**
   - Position device for recommended camera angle
   - Start session and begin exercise
   - Receive real-time audio feedback for major faults
   - Complete session and view detailed report

3. **After-Session Review:**
   - View timeline of poses and feedback
   - Review specific form corrections
   - Access corrective exercise recommendations
   - Track progress over time

### Expert Annotation

1. **Load Sessions:**
   - Select exercise type
   - Choose session for annotation
   - Review video with pose overlay

2. **Annotate Reps:**
   - Mark rep boundaries
   - Identify fault types and severity
   - Add notes and corrections
   - Submit annotations for model training

## API Documentation

### Analysis Endpoints

- `POST /api/v1/analysis/reanalyze` - Submit pose sequence for cloud analysis
- `GET /api/v1/analysis/results/{analysis_id}` - Get analysis results
- `GET /api/v1/analysis/status/{analysis_id}` - Check analysis status

### Model Endpoints

- `GET /api/v1/models/versions` - Get available model versions
- `GET /api/v1/models/latest/{exercise_type}` - Get latest model
- `POST /api/v1/models/check-updates` - Check for model updates

### Session Endpoints

- `POST /api/v1/sessions/create` - Create new session
- `GET /api/v1/sessions/{session_id}` - Get session details
- `PUT /api/v1/sessions/{session_id}/complete` - Complete session

## Testing

### Unit Tests
```bash
cd tests/unit
python -m pytest test_pose_preprocessing.py
python -m pytest test_exercise_heuristics.py
```

### Integration Tests
```bash
cd tests/integration
python -m pytest test_full_pipeline.py
```

### End-to-End Tests
```bash
cd tests/e2e
python -m pytest test_user_workflows.py
```

## Performance Metrics

### Success Criteria
- **Real-time false positive rate:** ≤ 5%
- **Precision of critical/major corrections:** ≥ 90%
- **Recall for safety-critical faults:** ≥ 85%
- **User trust signal:** ≥ 60% accept corrections
- **Latency:** ≤ 400ms (target ≤ 200ms)
- **Onboarding completion:** ≥ 80%

### Monitoring
- Real-time feedback statistics
- Model performance metrics
- User engagement analytics
- System latency monitoring

## Privacy & Security

### Data Protection
- **Local-first:** All analysis runs on-device by default
- **Opt-in cloud:** Users must explicitly consent to cloud analysis
- **Anonymization:** Only pose keypoints and derived features uploaded
- **Retention:** Clear data retention policies with user controls
- **Deletion:** Users can delete their data at any time

### Compliance
- GDPR compliant data handling
- Clear consent flows for data collection
- Granular opt-out controls
- Secure data transmission and storage

## Contributing

### Development Setup
1. Fork the repository
2. Create a feature branch
3. Make changes following the coding standards
4. Add tests for new functionality
5. Submit a pull request

### Code Standards
- Follow Flutter/Dart conventions for mobile app
- Follow PEP 8 for Python backend
- Add comprehensive tests for new features
- Update documentation for API changes

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Support

For questions, issues, or contributions:
- Create an issue in the GitHub repository
- Review the API documentation
- Check the test suite for usage examples

## Roadmap

### Phase 1 (Current)
- ✅ Core exercise analysis pipeline
- ✅ Real-time feedback system
- ✅ Cloud backend infrastructure
- ✅ Expert annotation tools

### Phase 2 (Planned)
- 🔄 Additional exercise types
- 🔄 Advanced temporal models
- 🔄 Personalized feedback
- 🔄 Social features

### Phase 3 (Future)
- 🔮 3D pose estimation
- 🔮 Multi-person analysis
- 🔮 Integration with wearables
- 🔮 Professional trainer dashboard