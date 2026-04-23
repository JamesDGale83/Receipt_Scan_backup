import pytest
from httpx import AsyncClient
import pytest_asyncio

@pytest_asyncio.fixture
async def auth_token(async_client: AsyncClient):
    await async_client.post(
        "/auth/register",
        json={
            "userName": "budgetuser",
            "userMail": "budget@example.com",
            "userPass": "password123"
        }
    )
    login_response = await async_client.post(
        "/auth/login",
        data={
            "username": "budget@example.com",
            "password": "password123"
        }
    )
    return login_response.json()["access_token"]

@pytest.fixture
def auth_headers(auth_token):
    return {"Authorization": f"Bearer {auth_token}"}

@pytest.mark.asyncio
async def test_set_budget_limit(async_client: AsyncClient, auth_headers):
    response = await async_client.put(
        "/budgets/limit",
        json={"budgetLimit": 500.00},
        headers=auth_headers
    )
    assert response.status_code == 200
    data = response.json()
    assert float(data["budgetLimit"]) == 500.0

@pytest.mark.asyncio
async def test_get_active_budget(async_client: AsyncClient, auth_headers):
    # Set limit first
    await async_client.put(
        "/budgets/limit",
        json={"budgetLimit": 500.00},
        headers=auth_headers
    )
    
    response = await async_client.get("/budgets/active", headers=auth_headers)
    assert response.status_code == 200
    data = response.json()
    assert float(data["budgetLimit"]) == 500.0

@pytest.mark.asyncio
async def test_update_budget_period(async_client: AsyncClient, auth_headers):
    response = await async_client.patch(
        "/budgets/period",
        json={"budgetStart": "2023-11-01", "budgetEnd": "2023-11-30"},
        headers=auth_headers
    )
    assert response.status_code == 200
    data = response.json()
    assert data["budgetStart"] == "2023-11-01"
    assert data["budgetEnd"] == "2023-11-30"

@pytest.mark.asyncio
async def test_get_budget_history(async_client: AsyncClient, auth_headers):
    response = await async_client.get("/budgets/history", headers=auth_headers)
    assert response.status_code == 200
    assert isinstance(response.json(), list)

@pytest.mark.asyncio
async def test_get_budget_summary_not_found(async_client: AsyncClient, auth_headers):
    response = await async_client.get("/budgets/9999/summary", headers=auth_headers)
    assert response.status_code == 404

@pytest.mark.asyncio
async def test_set_negative_budget(async_client: AsyncClient, auth_headers):
    response = await async_client.put(
        "/budgets/limit",
        json={"budgetLimit": -50.00},
        headers=auth_headers
    )
    # Pydantic or our route should reject this
    assert response.status_code in [400, 422]

@pytest_asyncio.fixture
async def auth_headers_other(async_client: AsyncClient):
    await async_client.post(
        "/auth/register",
        json={
            "userName": "otherbudget",
            "userMail": "otherbudget@example.com",
            "userPass": "password123"
        }
    )
    login_response = await async_client.post(
        "/auth/login",
        data={
            "username": "otherbudget@example.com",
            "password": "password123"
        }
    )
    token = login_response.json()["access_token"]
    return {"Authorization": f"Bearer {token}"}

@pytest.mark.asyncio
async def test_get_budget_summary_unauthorized(async_client: AsyncClient, auth_headers, auth_headers_other):
    # Set limit for user 1 to create a budget
    put_response = await async_client.put(
        "/budgets/limit",
        json={"budgetLimit": 1000.00},
        headers=auth_headers
    )
    budget_id = put_response.json()["budgetID"]
    
    # Try to access as user 2
    response = await async_client.get(f"/budgets/{budget_id}/summary", headers=auth_headers_other)
    assert response.status_code == 404
