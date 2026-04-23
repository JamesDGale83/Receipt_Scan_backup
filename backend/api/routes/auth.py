from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import OAuth2PasswordRequestForm
from datetime import timedelta

from core.domain import models
from api.routes import schemas
from core.services import user_service
from core.ports.user_repository import UserRepository
from api.dependencies.database import get_user_repository
from api.dependencies.auth import get_current_user
from api.adapters.auth.security import verify_password, create_access_token
from core.config import settings

router = APIRouter(prefix="/auth", tags=["Auth"])

# --------------------------------------------------
# REGISTER USER
# --------------------------------------------------
@router.post("/register", response_model=schemas.UserProfile, status_code=status.HTTP_201_CREATED)
async def register(user_dto: schemas.UserCreate, user_repo: UserRepository = Depends(get_user_repository)):
    """Create a new user account."""
    domain_user = models.User(
        userName=user_dto.userName,
        userMail=user_dto.userMail,
        userPass=user_dto.userPass
    )
    return await user_service.create_user(user_repo=user_repo, user=domain_user)

# --------------------------------------------------
# LOGIN
# --------------------------------------------------
@router.post("/login", response_model=schemas.TokenResponse)
async def login(form_data: OAuth2PasswordRequestForm = Depends(), user_repo: UserRepository = Depends(get_user_repository)):
    """OAuth2 compatible token login, getting an access token for future requests."""
    user = await user_repo.get_by_email(email=form_data.username)
    
    if not user or not verify_password(form_data.password, user.userPass):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Incorrect email or password",
            headers={"WWW-Authenticate": "Bearer"},
        )
    
    access_token_expires = timedelta(minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES)
    access_token = create_access_token(
        data={"sub": user.userMail}, expires_delta=access_token_expires
    )
    
    return {"access_token": access_token, "token_type": "bearer"}

# --------------------------------------------------
# GET CURRENT USER
# --------------------------------------------------
@router.get("/me", response_model=schemas.UserProfile)
async def get_me(current_user: models.User = Depends(get_current_user)):
    """Returns the currently authenticated user based on JWT."""
    return current_user

# --------------------------------------------------
# REFRESH TOKEN
# --------------------------------------------------
@router.post("/refresh", response_model=schemas.TokenResponse)
async def refresh_token(current_user: models.User = Depends(get_current_user)):
    """Generate a new access token for the authenticated user."""
    access_token_expires = timedelta(minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES)
    access_token = create_access_token(
        data={"sub": current_user.userMail},
        expires_delta=access_token_expires
    )
    
    return {"access_token": access_token, "token_type": "bearer"}

# --------------------------------------------------
# LOGOUT
# --------------------------------------------------
@router.post("/logout")
async def logout():
    """Since JWT is stateless, the frontend is responsible for deleting the token."""
    return {"message": "Successfully logged out"}

# --------------------------------------------------
# FORGOT PASSWORD
# --------------------------------------------------
@router.post("/forgot-password")
async def forgot_password():
    """Placeholder for reset password email implementation."""
    raise HTTPException(status_code=501, detail="Not implemented")

# --------------------------------------------------
# SETTINGS
# --------------------------------------------------
@router.patch("/settings", response_model=schemas.UserProfile)
async def update_settings(
    settings_dto: schemas.SettingsUpdate,
    current_user: models.User = Depends(get_current_user),
    user_repo: UserRepository = Depends(get_user_repository)
):
    """Updates the settings for the currently authenticated user."""
    if settings_dto.national_avg is not None:
        current_user.national_avg = settings_dto.national_avg
    if settings_dto.dark_mode is not None:
        current_user.dark_mode = settings_dto.dark_mode
        
    updated_user = await user_repo.update(current_user)
    return updated_user
