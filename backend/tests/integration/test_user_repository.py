import pytest
from sqlalchemy.ext.asyncio import AsyncSession
from api.adapters.repositories.user_repository_impl import UserRepositoryImpl
from core.domain.models import User
from api.adapters.auth.security import verify_password

@pytest.mark.asyncio
async def test_create_user(async_session: AsyncSession):
    repo = UserRepositoryImpl(async_session)
    
    user_data = User(
        userMail="test@example.com",
        userName="Test User",
        userPass="password123"
    )
    
    created_user = await repo.create(user_data)
    
    assert created_user.userID is not None
    assert created_user.userMail == "test@example.com"
    assert created_user.userName == "Test User"
    assert created_user.userPass != "password123"  # Should be hashed
    assert verify_password("password123", created_user.userPass)

@pytest.mark.asyncio
async def test_get_user_by_email(async_session: AsyncSession):
    repo = UserRepositoryImpl(async_session)
    
    user_data = User(
        userMail="findme@example.com",
        userName="Find Me",
        userPass="password123"
    )
    
    created_user = await repo.create(user_data)
    
    found_user = await repo.get_by_email("findme@example.com")
    
    assert found_user is not None
    assert found_user.userID == created_user.userID
    assert found_user.userName == "Find Me"

@pytest.mark.asyncio
async def test_get_user_by_id(async_session: AsyncSession):
    repo = UserRepositoryImpl(async_session)
    
    user_data = User(
        userMail="id@example.com",
        userName="ID User",
        userPass="password123"
    )
    
    created_user = await repo.create(user_data)
    
    found_user = await repo.get_by_id(created_user.userID)
    
    assert found_user is not None
    assert found_user.userMail == "id@example.com"
