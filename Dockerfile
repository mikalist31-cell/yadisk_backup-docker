FROM ghcr.io/astral-sh/uv:python3.12-bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    build-essential \
    libgl1 \
    libglib2.0-0 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/src

COPY pyproject.toml uv.lock ./
RUN uv sync --frozen --no-dev && uv pip install --python /opt/src/.venv/bin/python numpy

COPY . .

RUN printf 'import webui\n\nasync def app(scope, receive, send):\n    if scope["type"] in ("http", "websocket"):\n        headers = [(k, b"localhost:8000" if k == b"host" else (b"http://localhost:8000" if k == b"origin" else v)) for k, v in scope.get("headers", [])]\n        scope["headers"] = headers\n    await webui.app(scope, receive, send)\n' > /opt/src/docker_entry.py

WORKDIR /app
RUN mkdir -p /app /downloads

ENV PATH="/opt/src/.venv/bin:$PATH" \
    PYTHONPATH="/opt/src" \
    PYTHONUNBUFFERED=1 \
    YADISK_PORT=8000 \
    YADISK_HOST=0.0.0.0

EXPOSE 8000

CMD ["uvicorn", "docker_entry:app", "--app-dir", "/opt/src", "--host", "0.0.0.0", "--port", "8000"]
