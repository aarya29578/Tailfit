"""User measurements: save, list, delete."""

from datetime import datetime
from typing import Optional

from bson import ObjectId
from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field

from db import db
from auth_utils import current_user_id

router = APIRouter(prefix="/measurements", tags=["measurements"])


class MeasurementIn(BaseModel):
    source: str = Field(..., description="manual | ai | ocr")
    measurements: dict       # {"chest_cm": 92, "waist_cm": 80, ...}
    confidences: dict = {}
    height_cm: Optional[float] = None
    unit: str = "cm"
    notes: Optional[str] = None


class MeasurementOut(BaseModel):
    id: str
    source: str
    measurements: dict
    confidences: dict
    height_cm: Optional[float] = None
    unit: str
    notes: Optional[str] = None
    created_at: datetime


def _serialize(doc: dict) -> dict:
    doc["id"] = str(doc.pop("_id"))
    doc.pop("user_id", None)
    return doc


@router.post("", response_model=MeasurementOut)
async def create(payload: MeasurementIn, uid: str = Depends(current_user_id)):
    doc = payload.model_dump()
    doc["user_id"]    = ObjectId(uid)
    doc["created_at"] = datetime.utcnow()
    result = await db().measurements.insert_one(doc)
    doc["_id"] = result.inserted_id
    return _serialize(doc)


@router.get("", response_model=list[MeasurementOut])
async def list_all(uid: str = Depends(current_user_id), limit: int = 50):
    cursor = db().measurements.find({"user_id": ObjectId(uid)}).sort("created_at", -1).limit(limit)
    docs = await cursor.to_list(length=limit)
    return [_serialize(d) for d in docs]


@router.delete("/{measurement_id}")
async def delete(measurement_id: str, uid: str = Depends(current_user_id)):
    try:
        oid = ObjectId(measurement_id)
    except Exception:
        raise HTTPException(400, "Invalid measurement id")

    result = await db().measurements.delete_one({"_id": oid, "user_id": ObjectId(uid)})
    if result.deleted_count == 0:
        raise HTTPException(404, "Measurement not found")
    return {"deleted": True}
