"""User preferences: units, language, notifications, gender, height, etc."""

from bson import ObjectId
from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field

from db import db
from auth_utils import current_user_id

router = APIRouter(prefix="/settings", tags=["settings"])


class Settings(BaseModel):
    unit:          str  = Field("cm",  description="cm | inches")
    language:      str  = Field("en",  description="en | hi | es | ...")
    notifications: bool = True
    gender:        str | None = None       # male | female | other
    height_cm:     float | None = None
    name:          str | None = None


DEFAULTS = Settings().model_dump()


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
    data = payload.model_dump()
    await db().settings.update_one(
        {"user_id": ObjectId(uid)},
        {"$set": data},
        upsert=True,
    )
    return payload
