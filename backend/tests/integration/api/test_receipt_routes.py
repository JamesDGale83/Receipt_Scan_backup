import pytest
from httpx import AsyncClient
import pytest_asyncio

@pytest_asyncio.fixture
async def auth_token(async_client: AsyncClient):
    # Register a user and login to get a token
    await async_client.post(
        "/auth/register",
        json={
            "userName": "receiptuser",
            "userMail": "receipt@example.com",
            "userPass": "password123"
        }
    )
    login_response = await async_client.post(
        "/auth/login",
        data={
            "username": "receipt@example.com",
            "password": "password123"
        }
    )
    return login_response.json()["access_token"]

@pytest.fixture
def auth_headers(auth_token):
    return {"Authorization": f"Bearer {auth_token}"}

@pytest.mark.asyncio
async def test_get_receipts_empty(async_client: AsyncClient, auth_headers):
    response = await async_client.get("/receipts/", headers=auth_headers)
    assert response.status_code == 200
    assert response.json() == []

@pytest.mark.asyncio
async def test_upload_receipt(async_client: AsyncClient, auth_headers):
    # Create a dummy image file
    files = {"file": ("test.jpg", b"dummy image data", "image/jpeg")}
    response = await async_client.post("/receipts/", files=files, headers=auth_headers)
    
    assert response.status_code == 202
    data = response.json()
    assert "recID" in data
    assert data["status"] == "PENDING"
    
@pytest.mark.asyncio
async def test_get_receipt_by_id(async_client: AsyncClient, auth_headers):
    files = {"file": ("test.jpg", b"dummy image data", "image/jpeg")}
    upload_res = await async_client.post("/receipts/", files=files, headers=auth_headers)
    rec_id = upload_res.json()["recID"]
    
    response = await async_client.get(f"/receipts/{rec_id}", headers=auth_headers)
    assert response.status_code == 200
    data = response.json()
    assert data["recID"] == rec_id
    assert data["processing_status"] == "PENDING"

@pytest.mark.asyncio
async def test_get_receipt_status(async_client: AsyncClient, auth_headers):
    files = {"file": ("test.jpg", b"dummy image data", "image/jpeg")}
    upload_res = await async_client.post("/receipts/", files=files, headers=auth_headers)
    rec_id = upload_res.json()["recID"]
    
    response = await async_client.get(f"/receipts/{rec_id}/status", headers=auth_headers)
    assert response.status_code == 200
    data = response.json()
    assert data["recID"] == rec_id
    assert "processing_status" in data

@pytest.mark.asyncio
async def test_update_receipt(async_client: AsyncClient, auth_headers):
    files = {"file": ("test.jpg", b"dummy image data", "image/jpeg")}
    upload_res = await async_client.post("/receipts/", files=files, headers=auth_headers)
    rec_id = upload_res.json()["recID"]
    
    response = await async_client.patch(
        f"/receipts/{rec_id}", 
        json={"store_name": "Updated Store", "total_cost": 25.50},
        headers=auth_headers
    )
    assert response.status_code == 200
    data = response.json()
    assert data["store_name"] == "Updated Store"
    assert float(data["total_cost"]) == 25.5

@pytest.mark.asyncio
async def test_delete_receipt(async_client: AsyncClient, auth_headers):
    files = {"file": ("test.jpg", b"dummy image data", "image/jpeg")}
    upload_res = await async_client.post("/receipts/", files=files, headers=auth_headers)
    rec_id = upload_res.json()["recID"]
    
    del_res = await async_client.delete(f"/receipts/{rec_id}", headers=auth_headers)
    assert del_res.status_code == 200
    
    # Verify it's gone
    get_res = await async_client.get(f"/receipts/{rec_id}", headers=auth_headers)
    assert get_res.status_code == 404

@pytest_asyncio.fixture
async def auth_headers_other(async_client: AsyncClient):
    await async_client.post(
        "/auth/register",
        json={
            "userName": "otheruser",
            "userMail": "other@example.com",
            "userPass": "password123"
        }
    )
    login_response = await async_client.post(
        "/auth/login",
        data={
            "username": "other@example.com",
            "password": "password123"
        }
    )
    token = login_response.json()["access_token"]
    return {"Authorization": f"Bearer {token}"}

@pytest.mark.asyncio
async def test_get_receipt_unauthorized(async_client: AsyncClient, auth_headers, auth_headers_other):
    # Upload receipt as user 1
    files = {"file": ("test.jpg", b"dummy image data", "image/jpeg")}
    upload_res = await async_client.post("/receipts/", files=files, headers=auth_headers)
    rec_id = upload_res.json()["recID"]
    
    # Try to access as user 2
    response = await async_client.get(f"/receipts/{rec_id}", headers=auth_headers_other)
    assert response.status_code == 404  # Since it filters by userID, it should not be found

@pytest.mark.asyncio
async def test_update_receipt_unauthorized(async_client: AsyncClient, auth_headers, auth_headers_other):
    # Upload receipt as user 1
    files = {"file": ("test.jpg", b"dummy image data", "image/jpeg")}
    upload_res = await async_client.post("/receipts/", files=files, headers=auth_headers)
    rec_id = upload_res.json()["recID"]
    
    # Try to update as user 2
    response = await async_client.patch(
        f"/receipts/{rec_id}", 
        json={"store_name": "Hacked Store"},
        headers=auth_headers_other
    )
    assert response.status_code == 404
