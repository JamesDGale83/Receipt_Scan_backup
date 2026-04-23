import pytest
from httpx import AsyncClient
import pytest_asyncio

@pytest_asyncio.fixture
async def auth_token(async_client: AsyncClient):
    # Register a user and login to get a token
    await async_client.post(
        "/auth/register",
        json={
            "userName": "itemsuser",
            "userMail": "items@example.com",
            "userPass": "password123"
        }
    )
    login_response = await async_client.post(
        "/auth/login",
        data={
            "username": "items@example.com",
            "password": "password123"
        }
    )
    return login_response.json()["access_token"]

@pytest.fixture
def auth_headers(auth_token):
    return {"Authorization": f"Bearer {auth_token}"}

@pytest.mark.asyncio
async def test_get_items_empty(async_client: AsyncClient, auth_headers):
    # Compare prices should be empty initially
    response = await async_client.get("/items/compare-prices", headers=auth_headers)
    assert response.status_code == 200
    assert response.json() == []

@pytest.mark.asyncio
async def test_get_items_by_period(async_client: AsyncClient, auth_headers):
    response = await async_client.get("/items/by-period?start_date=2023-01-01&end_date=2023-12-31", headers=auth_headers)
    assert response.status_code == 200
    assert response.json() == []

# In order to test specific item modifications, we need an item to exist.
# However, items are created via receipt uploading typically, or we can mock/manually insert.
# For API Integration tests via HTTP, we flow through receipts if no direct item POST exists.

@pytest.mark.asyncio
async def test_item_not_found(async_client: AsyncClient, auth_headers):
    response = await async_client.get("/items/9999", headers=auth_headers)
    assert response.status_code == 404
