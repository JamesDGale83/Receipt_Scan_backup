from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer

from core.domain import models
from core.config import settings
from core.ports.user_repository import UserRepository
from api.dependencies.database import get_user_repository

from api.adapters.auth.security import decode_access_token

oauth2_scheme = OAuth2PasswordBearer(tokenUrl="auth/login")

async def get_current_user(
    token: str = Depends(oauth2_scheme), 
    user_repo: UserRepository = Depends(get_user_repository)
) -> models.User:
    """Dependency to get the current authenticated user from the database."""
    credentials_exception = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Could not validate credentials",
        headers={"WWW-Authenticate": "Bearer"},
    )
    
    email = decode_access_token(token)
    if email is None:
        print(f"DEBUG AUTH: Token decode failed for token: {token[:10]}...", flush=True)
        raise credentials_exception
        
    user = await user_repo.get_by_email(email=email)
    if user is None:
        print(f"DEBUG AUTH: User not found for email: {email}", flush=True)
        raise credentials_exception
    return user
