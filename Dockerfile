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

# Создаем каталоги томов, символические ссылки и обёртки запуска (ASGI + entrypoint)
RUN mkdir -p /app /downloads /opt/src/.models /opt/src/.cache && \
    rm -rf /opt/src/downloads && \
    ln -s /downloads /opt/src/downloads && \
    printf 'import webui\n\nasync def app(scope, receive, send):\n    if scope["type"] in ("http", "websocket"):\n        headers = [(k, b"localhost:8000" if k == b"host" else (b"http://localhost:8000" if k == b"origin" else v)) for k, v in scope.get("headers", [])]\n        scope["headers"] = headers\n    await webui.app(scope, receive, send)\n' > /opt/src/docker_entry.py && \
    printf '#!/bin/sh\nmkdir -p /app/.models /app/.cache /downloads\nfor f in .env cookies.json state.db unlim_state.db links_state.db upload_unlim_state.db people_sorter.db upload_unlim_config.json people_sorter_config.json; do\n    [ -e "/app/$f" ] || touch "/app/$f"\n    rm -rf "/opt/src/$f"\n    ln -s "/app/$f" "/opt/src/$f"\ndone\nrm -rf /opt/src/.models /opt/src/.cache\nln -s /app/.models /opt/src/.models\nln -s /app/.cache /opt/src/.cache\nexec uvicorn docker_entry:app --app-dir /opt/src --host 0.0.0.0 --port 8000\n' > /usr/local/bin/entrypoint.sh && \
    chmod +x /usr/local/bin/entrypoint.sh

WORKDIR /app

ENV PATH="/opt/src/.venv/bin:$PATH" \
    PYTHONPATH="/opt/src" \
    PYTHONUNBUFFERED=1 \
    YADISK_PORT=8000 \
    YADISK_HOST=0.0.0.0

EXPOSE 8000

CMD ["/usr/local/bin/entrypoint.sh"]
