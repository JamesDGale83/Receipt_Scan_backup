from fastapi import HTTPException
from typing import List

from core.domain import models
from core.ports.user_repository import UserRepository

async def create_user(user_repo: UserRepository, user: models.User) -> models.User:
    """Service to create a new user, ensuring email uniqueness."""
    existing_user = await user_repo.get_by_email(email=user.userMail)
    if existing_user:
        raise HTTPException(status_code=400, detail="Email already registered")
    
    return await user_repo.create(user=user)

async def get_user(user_repo: UserRepository, user_id: int) -> models.User:
    """Service to retrieve a user by ID."""
    db_user = await user_repo.get_by_id(user_id=user_id)
    if db_user is None:
        raise HTTPException(status_code=404, detail="User not found")
    return db_user

async def update_user_settings(user_repo: UserRepository, current_user: models.User, settings_dto: any) -> models.User:
    """Update settings like national average for the current user."""
    current_user.national_avg = settings_dto.national_avg
    return await user_repo.update(user=current_user)
