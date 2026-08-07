# syntax=docker/dockerfile:1

FROM python:3.12-slim AS runtime

WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    FASTMCP_HOST=0.0.0.0 \
    FASTMCP_PORT=8181 \
    MCP_MODE=readonly

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --create-home --shell /usr/sbin/nologin appuser

COPY pyproject.toml .
COPY src/ src/

RUN pip install . \
    && chown -R appuser:appuser /app

USER appuser

EXPOSE 8181

# Docker 部署使用 SSE；本地 IDE 集成请直接用 stdio，不必进容器
CMD ["kingdee-mcp", "--transport", "sse", "--mode", "readonly"]
