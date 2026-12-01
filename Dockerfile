# ==========================================
# RT Helpdesk - Dockerfile
# DevOps Final Project
# ==========================================

# Stage 1: Runtime
# Base image with Python 3.12
FROM python:3.12-slim-bookworm AS runtime

# Set working directory
WORKDIR /app

# Python environment settings
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

# Application version
ARG APP_VERSION=local
ENV APP_VERSION=${APP_VERSION}

# Copy and install runtime dependencies
# Copy requirements first for better caching
COPY requirements.txt .

RUN python -m pip install --no-cache-dir -r requirements.txt

# Copy application files
COPY app/ ./app/
COPY gunicorn.conf.py .

# Create non-root user and group
RUN groupadd -g 10001 appgroup && \
    useradd -u 10001 -g 10001 -M -s /usr/sbin/nologin appuser

# Run as non-root user
USER 10001:10001

# Application port
EXPOSE 8000

# Start Flask application using Gunicorn
CMD ["gunicorn", "--config", "gunicorn.conf.py", "app:create_app()"]


# ==========================================
# Stage 2: Test
# ==========================================

FROM runtime AS test

# Temporarily switch to root to install dependencies
USER root

# Install test dependencies
COPY requirements-dev.txt .

RUN python -m pip install --no-cache-dir -r requirements-dev.txt

# Copy test files
COPY tests/ ./tests/
COPY pytest.ini .

# Switch back to non-root user
USER 10001:10001

# Run automated tests
CMD ["python", "-m", "pytest", "-q", "-p", "no:cacheprovider"]


# ==========================================
# Stage 3: Final
# Default image without test dependencies
# ==========================================

FROM runtime AS final