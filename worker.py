
import os
from fastapi import FastAPI

app = FastAPI(
    title="Epic Yo JoyAI Worker",
    version="0.1.0",
    description="Isolated worker for JoyAI-Video-Edit integration",
)

@app.get("/health")
def health():
    return {
        "status": "ok",
        "service": "epicyo-joyai-worker",
        "engine": "JoyAI-Video-Edit",
        "inference_ready": False,
        "message": "Worker API is running; JoyAI model is not loaded."
    }

@app.get("/ready")
def ready():
    return {
        "ready": False,
        "reason": "JoyAI model runtime has not been installed or loaded."
    }

if __name__ == "__main__":
    import uvicorn

    uvicorn.run(
        app,
        host=os.getenv("JOYAI_HOST", "0.0.0.0"),
        port=int(os.getenv("JOYAI_PORT", "8080")),
    )
  
