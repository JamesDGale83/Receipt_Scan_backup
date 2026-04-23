from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from typing import Optional

from core.domain import models
from core.ports.user_repository import UserRepository
from api.adapters.auth.security import get_password_hash

class UserRepositoryImpl(UserRepository):
    def __init__(self, db: AsyncSession):
        self.db = db

    async def get_by_id(self, user_id: int) -> Optional[models.User]:
        query = select(models.User).where(models.User.userID == user_id)
        result = await self.db.execute(query)
        return result.scalar_one_or_none()

    async def get_by_email(self, email: str) -> Optional[models.User]:
        query = select(models.User).where(models.User.userMail == email)
        result = await self.db.execute(query)
        return result.scalar_one_or_none()

    async def create(self, user: models.User) -> models.User:
        hashed_password = get_password_hash(user.userPass)
        db_user = models.User(
            userMail=user.userMail,
            userName=user.userName,
            userPass=hashed_password
        )
        self.db.add(db_user)
        await self.db.commit()
        await self.db.refresh(db_user)
        return db_user

    async def update(self, user: models.User) -> models.User:
        self.db.add(user)
        await self.db.commit()
        await self.db.refresh(user)
        return user
