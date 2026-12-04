# Backend image. Build from the repository root:
#   docker build -f deploy/Dockerfile -t ait-backend .
# NOTE: written without a local Docker install; test before production use.
FROM python:3.12-slim

# OpenCV and MediaPipe (OpenGL ES / EGL) runtime libraries; ffmpeg turns
# browser camera recordings (WebM) into MP4 before analysis.
RUN apt-get update \
    && apt-get install -y --no-install-recommends libgl1 libglib2.0-0 libgles2 libegl1 ffmpeg \
    && rm -rf /var/lib/apt/lists/*

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    APP_ENV=production \
    UPLOAD_FOLDER=/data/uploads

WORKDIR /app
COPY backend/requirements.txt backend/requirements.txt
RUN pip install --no-cache-dir -r backend/requirements.txt "psycopg[binary]"

COPY ai ai
COPY backend backend
# The download is saved owner-only (0600) by root; the API runs as "ait"
# and must be able to read it.
RUN python ai/scripts/download_pose_model.py \
    && chmod -R a+rX ai/models \
    && useradd --create-home --uid 10001 ait \
    && mkdir -p /data/uploads \
    && chown -R ait /data

USER ait
WORKDIR /app/backend
EXPOSE 8000

# Behind the reverse proxy: trust its X-Forwarded-* headers so rate limits
# see the real client IP.
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000", \
     "--proxy-headers", "--forwarded-allow-ips", "*"]
