from pydantic_settings import BaseSettings

class Settings(BaseSettings):
    # App Settings
    app_name: str = "Receipt Scanner API"
    
    # Database Configuration
    DATABASE_URL: str = "postgresql+asyncpg://localhost:5432/receipt_scan_dev"
    DB_ECHO: bool = False
    
    # Security / JWT Configuration
    SECRET_KEY: str = "your-super-secret-key-change-in-production"
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 30
    
    # Analytics Defaults
    NATIONAL_INFLATION_DEFAULT: float = 2
    
    class Config:
        env_file = ".env"
        # Optional: Set extra to 'ignore' to ignore extra environment variables
        extra = "ignore"

# Instantiate singleton
settings = Settings()
