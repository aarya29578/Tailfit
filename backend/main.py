from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

# Routers (FIXED IMPORTS — no `backend.`)
from routers import (
    measure_router,
    ocr_router,
    validate_router,
)

# Measure two router
from routers.measure_two_router import router as measure_two_router

app = FastAPI(title="TailFit AI Measurement API")

# CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Register routers
app.include_router(measure_router.router, prefix="/api/v1")
app.include_router(ocr_router.router, prefix="/api/v1")
app.include_router(validate_router.router, prefix="/api/v1")
app.include_router(measure_two_router, prefix="/api/v1")

@app.get("/health")
def health():
    return {"status": "ok"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)
