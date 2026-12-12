FROM ghcr.io/astral-sh/uv:python3.12-bookworm-slim

# Устанавливаем curl для healthcheck и системные библиотеки для работы с медиа/лицами
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    build-essential \
    libgl1 \
    libglib2.0-0 \
    && rm -rf /var/lib/apt/lists/*

# Код программы кладем в /opt/src, чтобы монтирование /app не перезаписало файлы проекта
WORKDIR /opt/src

COPY pyproject.toml uv.lock ./
RUN uv sync --frozen --no-dev

COPY . .

# Делаем /app рабочей директорией для хранения БД, .env и cookies.json
WORKDIR /app
RUN mkdir -p /app /downloads

ENV PATH="/opt/src/.venv/bin:$PATH" \
    PYTHONPATH="/opt/src" \
    PYTHONUNBUFFERED=1 \
    YADISK_PORT=8000

EXPOSE 8000

# Запускаем веб-интерфейс из /opt/src, но с рабочей папкой /app
CMD ["uvicorn", "webui:app", "--app-dir", "/opt/src", "--host", "0.0.0.0", "--port", "8000"]
