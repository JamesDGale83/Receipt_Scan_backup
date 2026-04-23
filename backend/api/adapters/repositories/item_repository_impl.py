from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, or_, and_
from typing import List, Optional, Any
from datetime import date

from core.domain import models
from core.ports.item_repository import ItemRepository

class ItemRepositoryImpl(ItemRepository):
    def __init__(self, db: AsyncSession):
        self.db = db

    async def get_item_by_id(self, item_id: int, user_id: int) -> Optional[models.Item]:
        query = select(models.Item).where(
            models.Item.itemID == item_id,
            models.Item.userID == user_id
        )
        result = await self.db.execute(query)
        return result.scalar_one_or_none()

    async def update_item(self, item_id: int, user_id: int, **kwargs: Any) -> Optional[models.Item]:
        item = await self.get_item_by_id(item_id, user_id)
        if item:
            for key, value in kwargs.items():
                if hasattr(item, key):
                    setattr(item, key, value)
            await self.db.commit()
            await self.db.refresh(item)
        return item

    async def delete_item(self, item_id: int, user_id: int) -> bool:
        item = await self.get_item_by_id(item_id, user_id)
        if item:
            await self.db.delete(item)
            await self.db.commit()
            return True
        return False

    async def get_items_by_period(self, user_id: int, start_date: date, end_date: date) -> list[models.Item]:
        # Would require joining with Receipt to filter by purchase_date. Keep it simple for now or join.
        query = (
            select(models.Item, models.Receipt.purchase_date, models.Receipt.store_name)
            .join(models.Receipt, models.Item.recID == models.Receipt.recID)
            .where(
                models.Item.userID == user_id,
                or_(
                    and_(
                        models.Receipt.purchase_date >= start_date,
                        models.Receipt.purchase_date <= end_date
                    ),
                    models.Receipt.purchase_date == None
                )
            )
        )
        result = await self.db.execute(query)
        items = []
        for row in result.all():
            item = row[0]
            item.purchase_date = row[1]
            item.store_name = row[2]
            items.append(item)
        return items

    async def get_basket_items(self, user_id: int) -> list[models.Item]:
        query = select(models.Item).where(
            models.Item.userID == user_id,
            models.Item.inBasket == True
        )
        result = await self.db.execute(query)
        return list(result.scalars().all())

    async def get_items_by_name(self, user_id: int, item_name: str) -> list[models.Item]:
        query = select(models.Item).where(
            models.Item.userID == user_id,
            models.Item.itemName.ilike(item_name)
        )
        result = await self.db.execute(query)
        return list(result.scalars().all())

    async def create_item(self, item_data: models.Item) -> models.Item:
        self.db.add(item_data)
        await self.db.commit()
        await self.db.refresh(item_data)
        return item_data

    async def get_price_analysis(self, user_id: int, item_name: str, start_date: date, end_date: date) -> tuple[Optional[float], Optional[float]]:
        # Find price near start_date: closest date <= start_date
        query_start = (
            select(models.Item.itemPrice)
            .join(models.Receipt, models.Item.recID == models.Receipt.recID)
            .where(
                models.Item.userID == user_id,
                models.Item.itemName.ilike(item_name),
                models.Receipt.purchase_date <= start_date
            )
            .order_by(models.Receipt.purchase_date.desc())
            .limit(1)
        )
        res_start = await self.db.execute(query_start)
        p1 = res_start.scalar_one_or_none()

        # Find price near end_date: closest date <= end_date (but after start_date if possible)
        query_end = (
            select(models.Item.itemPrice)
            .join(models.Receipt, models.Item.recID == models.Receipt.recID)
            .where(
                models.Item.userID == user_id,
                models.Item.itemName.ilike(item_name),
                models.Receipt.purchase_date <= end_date
            )
            .order_by(models.Receipt.purchase_date.desc())
            .limit(1)
        )
        res_end = await self.db.execute(query_end)
        p2 = res_end.scalar_one_or_none()

        return p1, p2

    async def commit_transaction(self) -> None:
        await self.db.commit()
