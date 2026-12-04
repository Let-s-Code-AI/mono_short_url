import logging
import re
import secrets
import sqlite3
import string
import time
from collections.abc import Awaitable, Callable
from contextlib import asynccontextmanager

from fastapi import Depends, FastAPI, HTTPException, Request, Response
from fastapi.responses import RedirectResponse
from pydantic import BaseModel, HttpUrl

from config import Settings, get_settings
from db import get_db, init_db

ALPHABET = string.ascii_lowercase + string.digits
MAX_CODE_ATTEMPTS = 10
UNMATCHED_ROUTE = "unmatched"

access_logger = logging.getLogger("short_url.access")
if not access_logger.handlers:
    _handler = logging.StreamHandler()
    _handler.setFormatter(logging.Formatter("level=%(levelname)s %(message)s"))
    access_logger.addHandler(_handler)
    access_logger.setLevel(logging.INFO)

_NEEDS_QUOTES = re.compile(r'[\s"=\\]')


def logfmt_value(value: object) -> str:
    text = str(value)
    if text and not _NEEDS_QUOTES.search(text):
        return text
    escaped = text.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
    return f'"{escaped}"'


def logfmt(**fields: object) -> str:
    return " ".join(f"{key}={logfmt_value(value)}" for key, value in fields.items())


@asynccontextmanager
async def lifespan(_: FastAPI):
    init_db(get_settings().db_path)
    yield


app = FastAPI(title="Skracacz linków", lifespan=lifespan)


@app.middleware("http")
async def access_log(
    request: Request, call_next: Callable[[Request], Awaitable[Response]]
) -> Response:
    start = time.perf_counter()
    status = 500  # zostaje, gdy endpoint rzuci nieobsłużony wyjątek
    try:
        response = await call_next(request)
        status = response.status_code
        return response
    finally:
        route = request.scope.get("route")
        access_logger.info(
            logfmt(
                method=request.method,
                route=getattr(route, "path", UNMATCHED_ROUTE),
                path=request.url.path,
                status=status,
                duration_ms=f"{(time.perf_counter() - start) * 1000:.2f}",
                client=request.client.host if request.client else "-",
            )
        )


class LinkIn(BaseModel):
    url: HttpUrl


class LinkOut(BaseModel):
    code: str
    short_url: str
    url: str


class LinkStats(BaseModel):
    code: str
    url: str
    clicks: int


def generate_code(length: int) -> str:
    return "".join(secrets.choice(ALPHABET) for _ in range(length))


@app.post("/links", response_model=LinkOut, status_code=201)
def create_link(
    payload: LinkIn,
    db: sqlite3.Connection = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> LinkOut:
    url = str(payload.url)
    for _ in range(MAX_CODE_ATTEMPTS):
        code = generate_code(settings.code_length)
        try:
            db.execute("INSERT INTO links (code, url) VALUES (?, ?)", (code, url))
            db.commit()
        except sqlite3.IntegrityError:  # kolizja kodu - losujemy ponownie
            continue
        return LinkOut(code=code, short_url=f"/r/{code}", url=url)
    raise HTTPException(status_code=503, detail="Nie udało się wygenerować kodu")


@app.get("/r/{code}")
def redirect(
    code: str,
    db: sqlite3.Connection = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> RedirectResponse:
    row = db.execute(
        "UPDATE links SET clicks = clicks + 1 WHERE code = ? RETURNING url", (code,)
    ).fetchone()
    db.commit()
    if row is None:
        raise HTTPException(status_code=404, detail="Nie ma takiego kodu")
    return RedirectResponse(row["url"], status_code=settings.redirect_status)


@app.get("/links/{code}/stats", response_model=LinkStats)
def stats(code: str, db: sqlite3.Connection = Depends(get_db)) -> LinkStats:
    row = db.execute("SELECT code, url, clicks FROM links WHERE code = ?", (code,)).fetchone()
    if row is None:
        raise HTTPException(status_code=404, detail="Nie ma takiego kodu")
    return LinkStats(**dict(row))
