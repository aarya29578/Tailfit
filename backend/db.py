"""MongoDB connection for TailrFit backend."""

import os
from motor.motor_asyncio import AsyncIOMotorClient

MONGO_URL = os.getenv("MONGO_URL", "mongodb://localhost:27017")
DB_NAME = os.getenv("MONGO_DB", "tailrfit")

_client: AsyncIOMotorClient | None = None


def get_client() -> AsyncIOMotorClient:
    global _client
    if _client is None:
        _client = AsyncIOMotorClient(MONGO_URL)
    return _client


def db():
    return get_client()[DB_NAME]


async def ensure_indexes():
    """Create unique indexes on first run."""
    await db().users.create_index("email", unique=True)
    await db().measurements.create_index([("user_id", 1), ("created_at", -1)])
    await db().settings.create_index("user_id", unique=True)
    await db().password_resets.create_index("token", unique=True)
    await db().password_resets.create_index("expires_at", expireAfterSeconds=0)
