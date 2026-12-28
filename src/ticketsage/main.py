from fastapi import FastAPI

app = FastAPI(title="TicketSage")


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}
