FROM python:3.12-slim AS build

# mysqlclient has no Linux wheels, so it is compiled here and only the result is copied to the final image
RUN apt-get update \
    && apt-get install -y --no-install-recommends build-essential pkg-config default-libmysqlclient-dev \
    && rm -rf /var/lib/apt/lists/*

ENV UV_PROJECT_ENVIRONMENT=/venv \
    UV_COMPILE_BYTECODE=1

WORKDIR /app

COPY --from=ghcr.io/astral-sh/uv:0.13.4 /uv /usr/local/bin/uv
COPY pyproject.toml uv.lock ./
RUN uv sync --frozen --no-dev --no-cache


FROM python:3.12-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends libmariadb3 \
    && rm -rf /var/lib/apt/lists/*

ENV PYTHONUNBUFFERED=1 \
    PATH=/venv/bin:$PATH \
    PORT=5000

WORKDIR /app

COPY --from=build /venv /venv
COPY . .
# Nothing connects to the database during the build
RUN python manage.py collectstatic --noinput

EXPOSE 5000
CMD ["gunicorn", "analytics.wsgi", "-t", "36000", "--log-file", "-"]
