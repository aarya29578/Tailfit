from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

# Measurement routers (existing)
from routers import (
    measure_router,
    ocr_router,
    validate_router,
)
from routers.measure_two_router import router as measure_two_router

# New: auth, user data, settings (MongoDB-backed)
from routers.auth_router_v2 import router as auth_router_v2
from routers.measurements_router import router as measurements_router
from routers.settings_router import router as settings_router
from db import ensure_indexes


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Startup
    await ensure_indexes()
    yield
    # Shutdown (nothing to clean up)


app = FastAPI(title="TailFit API", lifespan=lifespan)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Existing measurement routers
app.include_router(measure_router.router, prefix="/api/v1")
app.include_router(ocr_router.router,     prefix="/api/v1")
app.include_router(validate_router.router, prefix="/api/v1")
app.include_router(measure_two_router,     prefix="/api/v1")

# New MongoDB-backed routers
app.include_router(auth_router_v2,        prefix="/api/v1")
app.include_router(measurements_router,   prefix="/api/v1")
app.include_router(settings_router,       prefix="/api/v1")


@app.get("/health")
def health():
    return {"status": "ok"}


if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)
