FROM python:3.13-slim

WORKDIR /app

RUN pip install --no-cache-dir uv

COPY pyproject.toml uv.lock ./
RUN uv sync --locked --no-dev --no-install-project --no-cache

COPY README.md ./
COPY src ./src
RUN uv sync --locked --no-dev --no-cache

EXPOSE 8000

CMD [".venv/bin/uvicorn", "ticketsage.main:app", "--host", "0.0.0.0", "--port", "8000"]
