import logging

import pytest

import main
from main import logfmt, logfmt_value

LOGGER = "short_url.access"


def _access_lines(caplog) -> list[str]:
    return [r.getMessage() for r in caplog.records if r.name == LOGGER]


def _fields(line: str) -> dict[str, str]:
    return dict(part.split("=", 1) for part in line.split())


@pytest.mark.parametrize(
    ("value", "expected"),
    [
        ("GET", "GET"),
        (307, "307"),
        ("", '""'),
        ("/a b", '"/a b"'),
        ('x"y', '"x\\"y"'),
        ("a=b", '"a=b"'),
        ("a\\b", '"a\\\\b"'),
        ("a\nb", '"a\\nb"'),
    ],
)
def test_logfmt_value(value, expected):
    assert logfmt_value(value) == expected


def test_logfmt_keeps_field_order():
    assert logfmt(method="GET", status=200) == "method=GET status=200"


def test_access_log_uses_route_template(client, caplog):
    caplog.set_level(logging.INFO, logger=LOGGER)
    code = client.post("/links", json={"url": "https://example.com"}).json()["code"]
    client.get(f"/r/{code}", follow_redirects=False)

    create, redirect = (_fields(line) for line in _access_lines(caplog))
    assert create["method"] == "POST"
    assert create["route"] == "/links"
    assert create["status"] == "201"
    assert redirect["route"] == "/r/{code}"
    assert redirect["path"] == f"/r/{code}"
    assert redirect["status"] == "307"
    assert redirect["client"] == "testclient"
    assert float(redirect["duration_ms"]) >= 0


def test_access_log_unmatched_route(client, caplog):
    caplog.set_level(logging.INFO, logger=LOGGER)
    client.get("/nie/ma/takiej/trasy")
    (line,) = _access_lines(caplog)
    assert _fields(line)["route"] == main.UNMATCHED_ROUTE
    assert _fields(line)["status"] == "404"


def test_access_log_on_unhandled_error(client, caplog, monkeypatch):
    def boom(_length: int) -> str:
        raise RuntimeError("awaria")

    monkeypatch.setattr(main, "generate_code", boom)
    caplog.set_level(logging.INFO, logger=LOGGER)
    with pytest.raises(RuntimeError):
        client.post("/links", json={"url": "https://example.com"})
    (line,) = _access_lines(caplog)
    assert _fields(line)["status"] == "500"
    assert _fields(line)["route"] == "/links"
