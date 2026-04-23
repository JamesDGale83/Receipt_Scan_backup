from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, func
from sqlalchemy.orm import selectinload
from typing import List, Optional, Any
from core.domain import models

class ReceiptRepositoryImpl:
    def __init__(self, db: AsyncSession):
        self.db = db

    async def create_receipt(self, receipt_data: models.Receipt, items_data: list[models.Item], user_id: int) -> models.Receipt:
        receipt_data.userID = user_id
        self.db.add(receipt_data)
        await self.db.flush()
        
        for item in items_data:
            item.recID = receipt_data.recID
            item.userID = user_id  # Explicit assign
            self.db.add(item)
            
        await self.db.commit()
        await self.db.refresh(receipt_data)
        return receipt_data

    async def get_user_receipts(self, user_id: int, skip: int = 0, limit: int = 10) -> list[models.Receipt]:
        query = select(models.Receipt).where(models.Receipt.userID == user_id).options(selectinload(models.Receipt.items)).offset(skip).limit(limit)
        result = await self.db.execute(query)
        receipts = list(result.scalars().all())
        for r in receipts:
            if r.total_cost is None or r.total_cost == 0.0:
                r.total_cost = sum(it.itemPrice for it in r.items) if r.items else 0.0
        return receipts

    async def get_user_receipt(self, receipt_id: int, user_id: int) -> Optional[models.Receipt]:
        query = select(models.Receipt).where(
            models.Receipt.recID == receipt_id,
            models.Receipt.userID == user_id
        ).options(selectinload(models.Receipt.items))
        result = await self.db.execute(query)
        receipt = result.scalar_one_or_none()
        if receipt and (receipt.total_cost is None or receipt.total_cost == 0.0):
            receipt.total_cost = sum(it.itemPrice for it in receipt.items) if receipt.items else 0.0
        return receipt

    async def get_all_receipts(self, user_id: int, skip: int = 0, limit: int = 100):
        query = (
            select(models.Receipt)
            .where(models.Receipt.userID == user_id)
            .offset(skip)
            .limit(limit)
    )
        result = await self.db.execute(query)
        return list(result.scalars().all())

    async def update_receipt_status(self, receipt_id: int, status: str) -> Optional[models.Receipt]:
        query = select(models.Receipt).where(models.Receipt.recID == receipt_id)
        result = await self.db.execute(query)
        receipt = result.scalar_one_or_none()
        if receipt:
            receipt.processing_status = status
            await self.db.commit()
            await self.db.refresh(receipt)
        return receipt

    async def get_receipt_by_id(self, receipt_id: int) -> Optional[models.Receipt]:
        query = select(models.Receipt).where(models.Receipt.recID == receipt_id).options(selectinload(models.Receipt.items))
        result = await self.db.execute(query)
        receipt = result.scalar_one_or_none()
        if receipt and (receipt.total_cost is None or receipt.total_cost == 0.0):
            receipt.total_cost = sum(it.itemPrice for it in receipt.items) if receipt.items else 0.0
        return receipt

    def add_items(self, db_items: list[models.Item]) -> None:
        self.db.add_all(db_items)

    async def update_receipt(self, receipt_id: int, **kwargs: Any) -> Optional[models.Receipt]:
        receipt = await self.get_receipt_by_id(receipt_id)
        if receipt:
            for key, value in kwargs.items():
                if hasattr(receipt, key):
                    setattr(receipt, key, value)
            await self.db.commit()
            await self.db.refresh(receipt)
        return receipt

    async def commit_transaction(self) -> None:
        await self.db.commit()

    async def delete_receipt(self, receipt_id: int) -> bool:
        receipt = await self.get_receipt_by_id(receipt_id)
        if receipt:
            await self.db.delete(receipt)
            await self.db.commit()
            return True
        return False

    async def get_receipt_date_range(self, user_id: int) -> tuple[Optional[object], Optional[object]]:
        query = select(
            func.min(models.Receipt.purchase_date),
            func.max(models.Receipt.purchase_date)
        ).where(models.Receipt.userID == user_id)
        result = await self.db.execute(query)
        return result.one()