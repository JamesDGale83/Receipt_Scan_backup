import asyncio
from sqlalchemy import select
from api.adapters.database import AsyncSessionLocal
from core.domain import models

async def check():
    async with AsyncSessionLocal() as session:
        # Check all users
        users_result = await session.execute(select(models.User))
        users = users_result.scalars().all()
        for user in users:
            print(f"User ID: {user.userID}, Name: {user.userName}, Dates: {user.basketStart} to {user.basketEnd}")
            
            # Check items in their basket
            items_result = await session.execute(select(models.InflationBasket).where(models.InflationBasket.userID == user.userID))
            items = items_result.scalars().all()
            if not items:
                print("  No items in basket.")
            for item in items:
                print(f"  Item ID: {item.itemID}, Old: {item.oldPrice}, New: {item.newPrice}")

if __name__ == "__main__":
    asyncio.run(check())
