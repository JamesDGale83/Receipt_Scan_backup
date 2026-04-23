from typing import Protocol, Optional
from core.domain import models

class UserRepository(Protocol):
    async def get_by_id(self, user_id: int) -> Optional[models.User]:
        ...

    async def get_by_email(self, email: str) -> Optional[models.User]:
        ...

    async def create(self, user: models.User) -> models.User:
        ...

    async def update(self, user: models.User) -> models.User:
        ...
