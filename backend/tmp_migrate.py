import asyncio
import os
from sqlalchemy.ext.asyncio import create_async_engine
from sqlalchemy import text
from core.config import settings

async def migrate():
    # Attempt to pull from environment first
    db_url = os.environ.get("DATABASE_URL")
    
    if not db_url:
        import getpass
        db_user = "postgres"  # run_backend.bat defaults to postgres
        print(f"PostgreSQL user: {db_user}")
        db_password = getpass.getpass("Enter PostgreSQL Password (leave blank if none): ")
        
        if db_password:
            db_url = f"postgresql+asyncpg://{db_user}:{db_password}@localhost:5432/receipt_scan_dev"
        else:
            db_url = f"postgresql+asyncpg://{db_user}@localhost:5432/receipt_scan_dev"
    
    print(f"Connecting to: {db_url}")
    engine = create_async_engine(db_url)
    
    async with engine.begin() as conn:
        print("Checking for dark_mode column...")
        try:
            await conn.execute(text("ALTER TABLE users ADD COLUMN dark_mode BOOLEAN DEFAULT FALSE;"))
            print("Successfully added dark_mode column to users table.")
        except Exception as e:
            print(f"Error migrating: {e}")
    
    await engine.dispose()

if __name__ == "__main__":
    asyncio.run(migrate())
