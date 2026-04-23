import pytest
import pytest_asyncio
from datetime import date
from sqlalchemy.ext.asyncio import AsyncSession
from api.adapters.repositories.budget_repository_impl import BudgetRepositoryImpl
from api.adapters.repositories.user_repository_impl import UserRepositoryImpl
from core.domain.models import Budget, User

@pytest_asyncio.fixture
async def sample_user(async_session: AsyncSession):
    user_repo = UserRepositoryImpl(async_session)
    user = User(userMail="budget_owner@example.com", userName="Budget Owner", userPass="pass")
    created = await user_repo.create(user)
    return await user_repo.get_by_id(created.userID)

@pytest.mark.asyncio
async def test_sync_user_budget_create(async_session: AsyncSession, sample_user):
    repo = BudgetRepositoryImpl(async_session)
    
    budget_data = Budget(
        userID=sample_user.userID,
        budgetStart=date(2023, 1, 1),
        budgetEnd=date(2023, 1, 31),
        budgetLimit=1000.0,
        budgetTotal=200.0,
        overBudget=False
    )
    
    synced = await repo.sync_user_budget(budget_data)
    
    assert synced.userID == sample_user.userID
    assert synced.budgetLimit == 1000.0
    assert synced.budgetTotal == 200.0

@pytest.mark.asyncio
async def test_sync_user_budget_update(async_session: AsyncSession, sample_user):
    repo = BudgetRepositoryImpl(async_session)
    
    # Create first
    initial_budget = Budget(
        userID=sample_user.userID,
        budgetStart=date(2023, 1, 1),
        budgetEnd=date(2023, 1, 31),
        budgetLimit=1000.0,
        budgetTotal=200.0,
        overBudget=False
    )
    await repo.sync_user_budget(initial_budget)
    
    # Update
    update_budget = Budget(
        userID=sample_user.userID,
        budgetTotal=500.0, # Modifying total
        budgetStart=date(2023, 1, 1),
        budgetEnd=date(2023, 1, 31),
        budgetLimit=1000.0,
        overBudget=False
    )
    
    synced = await repo.sync_user_budget(update_budget)
    
    assert synced.userID == sample_user.userID
    assert synced.budgetTotal == 500.0 # Should be updated
    assert synced.budgetLimit == 1000.0 # Should remain unchanged
