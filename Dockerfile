FROM ghcr.io/astral-sh/uv:python3.12-bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    build-essential \
    libgl1 \
    libglib2.0-0 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/src

COPY pyproject.toml uv.lock ./
RUN uv sync --frozen --all-extras --no-dev || uv sync --frozen --no-dev

COPY . .

# Точно отключаем проверку Host / Origin в middleware FastAPI, независимо от имён функций
RUN python3 -c "import pathlib, re; \
[p.write_text(re.sub(r'return\s+JSONResponse\(\s*status_code=403[^)]*\)', 'pass', p.read_text())) \
for p in pathlib.Path('/opt/src').rglob('*.py') if 'Forbidden host' in p.read_text() or 'Forbidden origin' in p.read_text()]"

WORKDIR /app
RUN mkdir -p /app /downloads

ENV PATH="/opt/src/.venv/bin:$PATH" \
    PYTHONPATH="/opt/src" \
    PYTHONUNBUFFERED=1 \
    YADISK_PORT=8000 \
    YADISK_HOST=0.0.0.0

EXPOSE 8000

CMD ["uvicorn", "webui:app", "--app-dir", "/opt/src", "--host", "0.0.0.0", "--port", "8000"]
