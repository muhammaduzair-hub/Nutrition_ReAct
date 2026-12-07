from pydantic_settings import BaseSettings

class Settings(BaseSettings):
    database_url: str = "sqlite:///./nutrition_react.db"
    gemini_api_key: str = ""
    usda_api_key: str = ""
    spoonacular_api_key: str = ""
    app_name: str = "Nutrition ReAct SaaS"
    debug: bool = True
    secret_key: str = "your-secret-key-change-in-production"
    
    class Config:
        env_file = ".env"

settings = Settings()
