"""User preferences: units, language, notifications, gender, height, etc."""

from bson import ObjectId
from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field

from db import db
from auth_utils import current_user_id

router = APIRouter(prefix="/settings", tags=["settings"])


from typing import Optional


class Settings(BaseModel):
    unit:          str  = Field("cm",  description="cm | inches")
    language:      str  = Field("en",  description="en | hi | es | ...")
    notifications: bool = True
    gender:        Optional[str]   = None  # male | female | other
    height_cm:     Optional[float] = None
    name:          Optional[str]   = None


DEFAULTS = Settings().dict()


@router.get("", response_model=Settings)
async def get_settings(uid: str = Depends(current_user_id)):
    doc = await db().settings.find_one({"user_id": ObjectId(uid)})
    if not doc:
        return Settings()
    doc.pop("_id", None)
    doc.pop("user_id", None)
    return Settings(**{**DEFAULTS, **doc})


@router.put("", response_model=Settings)
async def update_settings(payload: Settings, uid: str = Depends(current_user_id)):
    await db().settings.update_one(
        {"user_id": ObjectId(uid)},
        {"$set": payload.dict()},
        upsert=True,
    )
    return payload
