from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

# Routers
from backend.routers import (
    measure_router,
    ocr_router,
    validate_router,
)

# ✅ ADD THIS IMPORT
from backend.routers.measure_two_router import router as measure_two_router

app = FastAPI(title="TailFit AI Measurement API")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Existing routers
app.include_router(measure_router.router, prefix="/api/v1")
app.include_router(ocr_router.router, prefix="/api/v1")
app.include_router(validate_router.router, prefix="/api/v1")

# ✅ ADD THIS LINE
app.include_router(measure_two_router, prefix="/api/v1")

@app.get("/health")
def health():
    return {"status": "ok"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
