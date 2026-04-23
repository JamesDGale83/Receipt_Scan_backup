import asyncio
from sqlalchemy import update, select
from api.adapters.database import AsyncSessionLocal
from api.adapters.orm import start_mappers, items_table, inflation_baskets_table
from core.domain import models

async def repair():
    # Initialize mappers
    start_mappers()
    
    async with AsyncSessionLocal() as session:
        # Get all itemIDs currently in any basket
        # Using the table object directly for the select as well to be safe
        query = select(inflation_baskets_table.c.itemID, inflation_baskets_table.c.userID)
        result = await session.execute(query)
        basket_entries = result.all()
        
        print(f"Found {len(basket_entries)} items in inflation_baskets.")
        
        for item_id, user_id in basket_entries:
            # Using the table object directly for the update
            stmt = (
                update(items_table)
                .where(items_table.c.itemID == item_id, items_table.c.userID == user_id)
                .values(inBasket=True)
            )
            await session.execute(stmt)
            print(f"Set item {item_id} (User {user_id}) inBasket = True")
        
        await session.commit()
        print("Repair complete.")

if __name__ == "__main__":
    asyncio.run(repair())
