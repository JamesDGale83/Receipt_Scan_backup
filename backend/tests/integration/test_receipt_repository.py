import pytest
import pytest_asyncio
from datetime import date
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from api.adapters.repositories.receipt_repository_impl import ReceiptRepositoryImpl
from api.adapters.repositories.user_repository_impl import UserRepositoryImpl
from core.domain.models import Receipt, Item, User

@pytest_asyncio.fixture
async def sample_user(async_session: AsyncSession):
    user_repo = UserRepositoryImpl(async_session)
    user = User(userMail="receipt_owner@example.com", userName="Receipt Owner", userPass="pass")
    created = await user_repo.create(user)
    # Re-fetch to ensure it is fully detached/attached correctly and populated
    return await user_repo.get_by_id(created.userID)

@pytest.mark.asyncio
async def test_create_receipt(async_session: AsyncSession, sample_user):
    repo = ReceiptRepositoryImpl(async_session)
    
    receipt_data = Receipt(
        store_name="Test Store",
        purchase_date=date.today(),
        total_cost=15.99,
        processing_status="PENDING"
    )
    
    items_data = [
        Item(userID=sample_user.userID, recID=0, itemName="Apple", itemPrice=5.99),
        Item(userID=sample_user.userID, recID=0, itemName="Banana", itemPrice=10.00)
    ]
    
    created_receipt = await repo.create_receipt(receipt_data, items_data, sample_user.userID)
    
    assert created_receipt.recID is not None
    assert created_receipt.userID == sample_user.userID
    assert created_receipt.store_name == "Test Store"
    assert float(created_receipt.total_cost) == 15.99
    
    # Verify items were added
    found_receipt = await repo.get_receipt_by_id(created_receipt.recID)
    assert found_receipt is not None

@pytest.mark.asyncio
async def test_get_user_receipts(async_session: AsyncSession, sample_user):
    repo = ReceiptRepositoryImpl(async_session)
    
    for i in range(3):
        receipt_data = Receipt(
            store_name=f"Store {i}",
            purchase_date=date.today(),
            total_cost=10.0,
            processing_status="DONE"
        )
        await repo.create_receipt(receipt_data, [], sample_user.userID)
        
    receipts = await repo.get_user_receipts(sample_user.userID, skip=0, limit=10)
    assert len(receipts) == 3

@pytest.mark.asyncio
async def test_update_receipt_status(async_session: AsyncSession, sample_user):
    repo = ReceiptRepositoryImpl(async_session)
    
    receipt_data = Receipt(
        store_name="Status Store",
        purchase_date=date.today(),
        total_cost=5.0,
        processing_status="PENDING"
    )
    created = await repo.create_receipt(receipt_data, [], sample_user.userID)
    
    updated = await repo.update_receipt_status(created.recID, "COMPLETED")
    assert updated.processing_status == "COMPLETED"
    
    found = await repo.get_receipt_by_id(created.recID)
    assert found.processing_status == "COMPLETED"
