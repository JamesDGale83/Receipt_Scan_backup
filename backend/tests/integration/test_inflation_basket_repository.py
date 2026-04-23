import pytest
import pytest_asyncio
from sqlalchemy.ext.asyncio import AsyncSession
from api.adapters.repositories.inflation_basket_repository_impl import InflationBasketRepositoryImpl
from api.adapters.repositories.user_repository_impl import UserRepositoryImpl
from core.domain.models import InflationBasket, User

@pytest_asyncio.fixture
async def sample_user(async_session: AsyncSession):
    user_repo = UserRepositoryImpl(async_session)
    user = User(userMail="inflation_owner@example.com", userName="Inflation Owner", userPass="pass")
    return await user_repo.create(user)

@pytest_asyncio.fixture
async def sample_basket(async_session: AsyncSession, sample_user):
    # Depending on DB structure, you might need to insert a seed basket manually here
    # Since we test the update method which expects an existing basket
    basket = InflationBasket(userID=sample_user.userID, itemID=1)
    async_session.add(basket)
    await async_session.commit()
    await async_session.refresh(basket)
    return basket

@pytest.mark.asyncio
async def test_update_user_inflation_basket(async_session: AsyncSession, sample_user, sample_basket):
    repo = InflationBasketRepositoryImpl(async_session)
    
    item_ids = [101, 102, 103]
    updated_basket = await repo.update_user_inflation_basket(sample_user.userID, item_ids)
    
    assert updated_basket is not None
    assert updated_basket.userID == sample_user.userID
    assert updated_basket.basket_item_id_list == item_ids

@pytest.mark.asyncio
async def test_update_user_inflation_basket_not_found(async_session: AsyncSession):
    repo = InflationBasketRepositoryImpl(async_session)
    
    updated_basket = await repo.update_user_inflation_basket(9999, [1])
    
    assert updated_basket is None
