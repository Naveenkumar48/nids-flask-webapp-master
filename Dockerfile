# ── Build stage ────────────────────────────────────────
FROM python:3.11-slim AS base

# Security: run as non-root
RUN addgroup --system nids && adduser --system --ingroup nids nids

WORKDIR /app

# Install dependencies first (layer caching)
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application files
COPY app.py .
COPY model.pkl .
COPY templates/ templates/
COPY static/   static/

# Transfer ownership
RUN chown -R nids:nids /app
USER nids

# ── Runtime ────────────────────────────────────────────
EXPOSE 5000

ENV FLASK_ENV=production \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

# Health check
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:5000/health')" || exit 1

CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "2", "--timeout", "60", "app:app"]