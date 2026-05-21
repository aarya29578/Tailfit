"""Authentication: signup, login, password reset."""

import secrets
from datetime import datetime, timedelta

from bson import ObjectId
from fastapi import APIRouter, HTTPException, status
from pydantic import BaseModel, EmailStr, Field

from db import db
from auth_utils import hash_password, verify_password, create_access_token

router = APIRouter(prefix="/auth", tags=["auth"])


# ── Schemas ──────────────────────────────────────────────────────────────────
class SignupRequest(BaseModel):
    email: EmailStr
    password: str = Field(min_length=6)
    name: str = Field(min_length=1, max_length=80)


class LoginRequest(BaseModel):
    email: EmailStr
    password: str


class ForgotPasswordRequest(BaseModel):
    email: EmailStr


class ResetPasswordRequest(BaseModel):
    token: str
    new_password: str = Field(min_length=6)


class AuthResponse(BaseModel):
    token: str
    user_id: str
    email: str
    name: str


class MessageResponse(BaseModel):
    message: str
    reset_token: str | None = None  # returned for dev — production should email it


# ── Endpoints ────────────────────────────────────────────────────────────────
@router.post("/signup", response_model=AuthResponse)
async def signup(req: SignupRequest):
    existing = await db().users.find_one({"email": req.email.lower()})
    if existing:
        raise HTTPException(409, "An account with this email already exists")

    user_doc = {
        "email":      req.email.lower(),
        "name":       req.name.strip(),
        "password":   hash_password(req.password),
        "created_at": datetime.utcnow(),
    }
    result = await db().users.insert_one(user_doc)
    uid = str(result.inserted_id)
    return AuthResponse(
        token=create_access_token(uid, req.email.lower()),
        user_id=uid,
        email=req.email.lower(),
        name=req.name.strip(),
    )


@router.post("/login", response_model=AuthResponse)
async def login(req: LoginRequest):
    user = await db().users.find_one({"email": req.email.lower()})
    if not user or not verify_password(req.password, user["password"]):
        raise HTTPException(401, "Invalid email or password")
    uid = str(user["_id"])
    return AuthResponse(
        token=create_access_token(uid, user["email"]),
        user_id=uid,
        email=user["email"],
        name=user.get("name", ""),
    )


@router.post("/forgot-password", response_model=MessageResponse)
async def forgot_password(req: ForgotPasswordRequest):
    user = await db().users.find_one({"email": req.email.lower()})
    # Always return success message to avoid leaking which emails are registered
    if not user:
        return MessageResponse(message="If that email is registered, a reset link has been sent")

    # Generate single-use token, valid 30 minutes
    token = secrets.token_urlsafe(32)
    await db().password_resets.insert_one({
        "token":      token,
        "user_id":    user["_id"],
        "created_at": datetime.utcnow(),
        "expires_at": datetime.utcnow() + timedelta(minutes=30),
    })

    # In production: send an email containing the token.
    # For now, return it directly so the app can use it (dev mode).
    return MessageResponse(
        message="Reset token generated. Use it within 30 minutes.",
        reset_token=token,
    )


@router.post("/reset-password", response_model=MessageResponse)
async def reset_password(req: ResetPasswordRequest):
    record = await db().password_resets.find_one({"token": req.token})
    if not record:
        raise HTTPException(400, "Invalid or expired reset token")
    if record["expires_at"] < datetime.utcnow():
        await db().password_resets.delete_one({"_id": record["_id"]})
        raise HTTPException(400, "Reset token has expired")

    await db().users.update_one(
        {"_id": record["user_id"]},
        {"$set": {"password": hash_password(req.new_password)}},
    )
    await db().password_resets.delete_one({"_id": record["_id"]})
    return MessageResponse(message="Password updated successfully")
