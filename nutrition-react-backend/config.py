from pydantic_settings import BaseSettings

class Settings(BaseSettings):
    database_url: str = "sqlite:///./nutrition_react.db"
    gemini_api_key: str = ""
    llm_api_key: str = ""  # LLM_API_KEY in .env
    llm_base_url: str = "https://api.groq.com/openai/v1"  # any OpenAI-compatible provider
    llm_model: str = "openai/gpt-oss-120b"  # Groq; checked against its live /models list. Override with LLM_MODEL in .env
    usda_api_key: str = ""
    spoonacular_api_key: str = ""
    app_name: str = "Nutrition ReAct SaaS"
    debug: bool = True
    secret_key: str = "your-secret-key-change-in-production"
    
    class Config:
        env_file = ".env"

settings = Settings()
