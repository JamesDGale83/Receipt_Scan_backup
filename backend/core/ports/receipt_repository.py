from typing import Protocol, List, Optional, Any
from core.domain import models
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from sqlalchemy.orm import selectinload

class ReceiptRepository(Protocol):
    async def create_receipt(self, receipt_data: models.Receipt, items_data: List[models.Item], user_id: int) -> models.Receipt:
        ...

    async def get_user_receipts(self, user_id: int, skip: int = 0, limit: int = 10) -> List[models.Receipt]:
        ...

    async def get_user_receipt(self, receipt_id: int, user_id: int) -> Optional[models.Receipt]:
        ...

    async def get_all_receipts(self, skip: int = 0, limit: int = 100) -> List[models.Receipt]:
        ...

    async def update_receipt_status(self, receipt_id: int, status: str) -> Optional[models.Receipt]:
        ...

    async def get_receipt_by_id(self, receipt_id: int) -> Optional[models.Receipt]:
        ...

    def add_items(self, db_items: List[models.Item]) -> None:
        ...

    async def update_receipt(self, receipt_id: int, **kwargs: Any) -> Optional[models.Receipt]:
        ...
        
    async def commit_transaction(self) -> None:
        """Explicit transaction commit hook since services orchestrate complex transactions."""
        ...

    async def delete_receipt(self, receipt_id: int) -> bool:
        ...

    async def get_receipt_date_range(self, user_id: int) -> tuple[Optional[object], Optional[object]]:
        ...

class ReceiptRepositoryImpl:
    def __init__(self, db: AsyncSession):
        self.db = db

    async def create_receipt(self, receipt_data, items_data, user_id):
        receipt_data.userID = user_id
        self.db.add(receipt_data)
        await self.db.flush()

        for item in items_data:
            item.recID = receipt_data.recID
            item.userID = user_id
            self.db.add(item)

        await self.db.commit()
        await self.db.refresh(receipt_data)
        return receipt_data

    async def get_user_receipts(self, user_id: int, skip: int = 0, limit: int = 10):
        query = select(models.Receipt).where(models.Receipt.userID == user_id).options(selectinload(models.Receipt.items))
        result = await self.db.execute(query)
        return list(result.scalars().all())