from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, update
from typing import Optional
from datetime import date

from core.domain import models
from core.ports.basket_repository import BasketRepository

class BasketRepositoryImpl(BasketRepository):
    def __init__(self, db: AsyncSession):
        self.db = db

    async def get_basket_period(self, user_id: int) -> tuple[Optional[date], Optional[date]]:
        query = select(models.User.basketStart, models.User.basketEnd).where(models.User.userID == user_id)
        result = await self.db.execute(query)
        row = result.first()
        if row:
            return row[0], row[1]
        return None, None

    async def update_basket_period(self, user_id: int, start_date: date, end_date: date) -> bool:
        stmt = (
            update(models.User)
            .where(models.User.userID == user_id)
            .values(basketStart=start_date, basketEnd=end_date)
        )
        await self.db.execute(stmt)
        await self.db.commit()
        return True

    async def reset_basket_period(self, user_id: int) -> bool:
        stmt = (
            update(models.User)
            .where(models.User.userID == user_id)
            .values(basketStart=None, basketEnd=None)
        )
        await self.db.execute(stmt)
        await self.db.commit()
        return True

    async def get_basket_items(self, user_id: int) -> list[models.InflationBasket]:
        query = select(models.InflationBasket).where(models.InflationBasket.userID == user_id)
        result = await self.db.execute(query)
        return list(result.scalars().all())

    async def update_item_analysis(self, basket_id: int, old_price: float, new_price: float) -> bool:
        stmt = (
            update(models.InflationBasket)
            .where(models.InflationBasket.basketID == basket_id)
            .values(
                oldPrice=old_price,
                newPrice=new_price,
                diffPrice=new_price - old_price
            )
        )
        await self.db.execute(stmt)
        await self.db.commit()
        return True

    async def add_item_to_basket(self, user_id: int, item_id: int) -> bool:
        # Check if already exists
        query = select(models.InflationBasket).where(
            models.InflationBasket.userID == user_id,
            models.InflationBasket.itemID == item_id
        )
        result = await self.db.execute(query)
        if result.scalar_one_or_none():
            return True

        # Get period if exists
        s, e = await self.get_basket_period(user_id)
        
        new_entry = models.InflationBasket(
            userID=user_id,
            itemID=item_id,
            basketStart=s,
            basketEnd=e
        )
        self.db.add(new_entry)

        # SYNC: Update the inBasket flag in the items table
        stmt = (
            update(models.Item)
            .where(models.Item.itemID == item_id, models.Item.userID == user_id)
            .values(inBasket=True)
        )
        await self.db.execute(stmt)

        await self.db.commit()
        return True

    async def remove_item_from_basket(self, user_id: int, item_id: int) -> bool:
        from sqlalchemy import delete
        stmt_del = delete(models.InflationBasket).where(
            models.InflationBasket.userID == user_id,
            models.InflationBasket.itemID == item_id
        )
        await self.db.execute(stmt_del)

        # SYNC: Update the inBasket flag in the items table
        stmt_upd = (
            update(models.Item)
            .where(models.Item.itemID == item_id, models.Item.userID == user_id)
            .values(inBasket=False)
        )
        await self.db.execute(stmt_upd)

        await self.db.commit()
        return True
