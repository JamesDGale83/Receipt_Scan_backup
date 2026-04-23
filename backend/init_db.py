import asyncio
from api.adapters.orm import metadata
from api.adapters.database import engine  # your async SQLAlchemy engine

async def create_tables():
    async with engine.begin() as conn:
        await conn.run_sync(metadata.create_all)
        print("All tables created!")

if __name__ == "__main__":
    asyncio.run(create_tables())