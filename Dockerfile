FROM ghcr.io/astral-sh/uv:python3.12-bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    build-essential \
    libgl1 \
    libglib2.0-0 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/src

COPY pyproject.toml uv.lock ./
RUN uv sync --frozen --no-dev

COPY . .

# Снимаем блокировку доступа по внешнему IP и Tailscale (Forbidden host / Origin)
RUN python3 -c "import pathlib; \
[p.write_text(p.read_text().replace('Forbidden host', 'Allowed host').replace('if host not in', 'if False and host not in').replace('if not _is_allowed_host(', 'if False and not _is_allowed_host(')) \
for p in pathlib.Path('/opt/src').rglob('*.py') if 'Forbidden host' in p.read_text()]"

WORKDIR /app
RUN mkdir -p /app /downloads

ENV PATH="/opt/src/.venv/bin:$PATH" \
    PYTHONPATH="/opt/src" \
    PYTHONUNBUFFERED=1 \
    YADISK_PORT=8000 \
    YADISK_HOST=0.0.0.0

EXPOSE 8000

CMD ["uvicorn", "webui:app", "--app-dir", "/opt/src", "--host", "0.0.0.0", "--port", "8000"]
