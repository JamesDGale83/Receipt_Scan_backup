import pytest
from httpx import AsyncClient
import pytest_asyncio

@pytest_asyncio.fixture
async def auth_token(async_client: AsyncClient):
    await async_client.post(
        "/auth/register",
        json={
            "userName": "basketuser",
            "userMail": "basket@example.com",
            "userPass": "password123"
        }
    )
    login_response = await async_client.post(
        "/auth/login",
        data={
            "username": "basket@example.com",
            "password": "password123"
        }
    )
    return login_response.json()["access_token"]

@pytest.fixture
def auth_headers(auth_token):
    return {"Authorization": f"Bearer {auth_token}"}

@pytest.mark.asyncio
async def test_get_basket_status_empty(async_client: AsyncClient, auth_headers):
    response = await async_client.get("/basket/status", headers=auth_headers)
    assert response.status_code == 200
    data = response.json()
    assert data["basketStart"] is None
    assert data["basketEnd"] is None

@pytest.mark.asyncio
async def test_update_basket_period(async_client: AsyncClient, auth_headers):
    response = await async_client.patch(
        "/basket/period", 
        json={"basketStart": "2023-10-01", "basketEnd": "2023-10-31"},
        headers=auth_headers
    )
    assert response.status_code == 200
    data = response.json()
    assert data["basketStart"] == "2023-10-01"
    assert data["basketEnd"] == "2023-10-31"

    # Verify status reflects it
    status_res = await async_client.get("/basket/status", headers=auth_headers)
    assert status_res.json()["basketStart"] == "2023-10-01"

@pytest.mark.asyncio
async def test_reset_basket(async_client: AsyncClient, auth_headers):
    # Set it first
    await async_client.patch(
        "/basket/period", 
        json={"basketStart": "2023-10-01", "basketEnd": "2023-10-31"},
        headers=auth_headers
    )
    
    # Reset
    response = await async_client.post("/basket/reset", headers=auth_headers)
    assert response.status_code == 200
    data = response.json()
    assert data["basketStart"] is None
    assert data["basketEnd"] is None

@pytest.mark.asyncio
async def test_get_basket_items_empty(async_client: AsyncClient, auth_headers):
    response = await async_client.get("/basket/items", headers=auth_headers)
    assert response.status_code == 200
    assert response.json() == []
