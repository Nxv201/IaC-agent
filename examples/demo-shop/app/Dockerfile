FROM python:3.12-slim

WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY src/ ./src/

# Chạy bằng user không phải root (khớp securityContext trong manifest Kubernetes).
RUN useradd --uid 10001 --no-create-home app
USER 10001

EXPOSE 8080
CMD ["uvicorn", "src.main:app", "--host", "0.0.0.0", "--port", "8080"]
