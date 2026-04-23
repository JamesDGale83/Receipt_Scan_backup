import pytest
from httpx import AsyncClient

@pytest.mark.asyncio
async def test_register_user(async_client: AsyncClient):
    response = await async_client.post(
        "/auth/register",
        json={
            "userName": "testuser",
            "userMail": "test@example.com",
            "userPass": "password123"
        }
    )
    assert response.status_code == 201
    data = response.json()
    assert data["userName"] == "testuser"
    assert data["userMail"] == "test@example.com"
    assert "userID" in data
    assert "userPass" not in data

@pytest.mark.asyncio
async def test_login_user(async_client: AsyncClient):
    # First register
    await async_client.post(
        "/auth/register",
        json={
            "userName": "loginuser",
            "userMail": "login@example.com",
            "userPass": "password123"
        }
    )
    
    # Then login
    response = await async_client.post(
        "/auth/login",
        data={
            "username": "login@example.com",
            "password": "password123"
        }
    )
    assert response.status_code == 200
    data = response.json()
    assert "access_token" in data
    assert data["token_type"] == "bearer"

@pytest.mark.asyncio
async def test_get_me(async_client: AsyncClient):
    # Register and login
    await async_client.post(
        "/auth/register",
        json={
            "userName": "meuser",
            "userMail": "me@example.com",
            "userPass": "password123"
        }
    )
    
    login_response = await async_client.post(
        "/auth/login",
        data={
            "username": "me@example.com",
            "password": "password123"
        }
    )
    token = login_response.json()["access_token"]
    
    # Get profile
    response = await async_client.get(
        "/auth/me",
        headers={"Authorization": f"Bearer {token}"}
    )
    assert response.status_code == 200
    data = response.json()
    assert data["userName"] == "meuser"
    assert data["userMail"] == "me@example.com"
    assert "userID" in data

@pytest.mark.asyncio
async def test_login_invalid_credentials(async_client: AsyncClient):
    # Register first
    await async_client.post(
        "/auth/register",
        json={
            "userName": "badlogin",
            "userMail": "badlogin@example.com",
            "userPass": "password123"
        }
    )
    
    # Login with wrong password
    response = await async_client.post(
        "/auth/login",
        data={
            "username": "badlogin@example.com",
            "password": "wrongpassword"
        }
    )
    assert response.status_code == 401
    
    # Login with non-existent email
    response2 = await async_client.post(
        "/auth/login",
        data={
            "username": "nobody@example.com",
            "password": "password123"
        }
    )
    assert response2.status_code == 401
