"""demo-shop API: một API bán hàng tối giản để minh họa hạ tầng, không phải ứng dụng thật.

Endpoint:
  GET  /healthz   liveness: process còn sống
  GET  /readyz    readiness: kết nối được Postgres
  GET  /products  danh sách sản phẩm
  POST /orders    tạo đơn hàng {"product_id": 1, "quantity": 2}
  GET  /metrics   metric Prometheus (RED: rate, errors, duration)
"""

import os
import time

from fastapi import FastAPI, HTTPException, Request, Response
from prometheus_client import CONTENT_TYPE_LATEST, Counter, Histogram, generate_latest
from psycopg_pool import ConnectionPool
from pydantic import BaseModel, Field

DATABASE_URL = os.environ["DATABASE_URL"]
# Số kết nối tối đa mỗi pod. Tổng = DB_POOL_MAX x số pod, phải nhỏ hơn max_connections của RDS.
DB_POOL_MAX = int(os.environ.get("DB_POOL_MAX", "5"))

pool = ConnectionPool(DATABASE_URL, min_size=1, max_size=DB_POOL_MAX, timeout=2, open=False)
app = FastAPI(title="demo-shop")

REQUESTS = Counter(
    "http_requests_total",
    "HTTP requests",
    ["method", "route", "code"],
)
LATENCY = Histogram(
    "http_request_duration_seconds",
    "HTTP request latency",
    ["method", "route"],
    # Có bucket 0.3 s vì SLO độ trễ là "99% request dưới 300 ms".
    buckets=(0.025, 0.05, 0.1, 0.2, 0.3, 0.5, 1, 2, 5),
)


@app.on_event("startup")
def startup() -> None:
    pool.open()
    with pool.connection() as conn:
        conn.execute(
            """
            CREATE TABLE IF NOT EXISTS products (
              id SERIAL PRIMARY KEY, name TEXT NOT NULL, price_vnd INTEGER NOT NULL);
            CREATE TABLE IF NOT EXISTS orders (
              id SERIAL PRIMARY KEY, product_id INTEGER REFERENCES products(id),
              quantity INTEGER NOT NULL, created_at TIMESTAMPTZ DEFAULT now());
            INSERT INTO products (name, price_vnd)
              SELECT * FROM (VALUES ('Ca phe sua da', 29000), ('Banh mi', 25000)) AS v
              WHERE NOT EXISTS (SELECT 1 FROM products);
            """
        )


@app.on_event("shutdown")
def shutdown() -> None:
    pool.close()


@app.middleware("http")
async def record_metrics(request: Request, call_next):
    start = time.perf_counter()
    code = 500
    try:
        response = await call_next(request)
        code = response.status_code
        return response
    finally:
        route = request.scope.get("route")
        path = route.path if route else "unmatched"
        if path != "/metrics":
            REQUESTS.labels(request.method, path, str(code)).inc()
            LATENCY.labels(request.method, path).observe(time.perf_counter() - start)


@app.get("/healthz")
def healthz():
    return {"status": "ok"}


@app.get("/readyz")
def readyz():
    try:
        with pool.connection() as conn:
            conn.execute("SELECT 1")
    except Exception as exc:  # noqa: BLE001
        raise HTTPException(status_code=503, detail="database unavailable") from exc
    return {"status": "ready"}


@app.get("/products")
def list_products():
    with pool.connection() as conn:
        rows = conn.execute("SELECT id, name, price_vnd FROM products ORDER BY id").fetchall()
    return [{"id": r[0], "name": r[1], "price_vnd": r[2]} for r in rows]


class OrderIn(BaseModel):
    product_id: int
    quantity: int = Field(gt=0, le=100)


@app.post("/orders", status_code=201)
def create_order(order: OrderIn):
    with pool.connection() as conn:
        row = conn.execute(
            "INSERT INTO orders (product_id, quantity) VALUES (%s, %s) RETURNING id",
            (order.product_id, order.quantity),
        ).fetchone()
    return {"id": row[0]}


@app.get("/metrics")
def metrics():
    return Response(generate_latest(), media_type=CONTENT_TYPE_LATEST)
