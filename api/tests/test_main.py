import sqlite3


def test_create_and_redirect(client):
    r = client.post("/links", json={"url": "https://example.com/dluga/sciezka"})
    assert r.status_code == 201
    code = r.json()["code"]
    assert len(code) == 4

    r = client.get(f"/r/{code}", follow_redirects=False)
    assert r.status_code == 307
    assert r.headers["location"] == "https://example.com/dluga/sciezka"


def test_unknown_code_returns_404(client):
    assert client.get("/r/nope", follow_redirects=False).status_code == 404
    assert client.get("/links/nope/stats").status_code == 404


def test_invalid_url_returns_422(client):
    assert client.post("/links", json={"url": "to nie jest url"}).status_code == 422


def test_click_counter(client):
    code = client.post("/links", json={"url": "https://example.com"}).json()["code"]
    assert client.get(f"/links/{code}/stats").json()["clicks"] == 0
    client.get(f"/r/{code}", follow_redirects=False)
    client.get(f"/r/{code}", follow_redirects=False)
    assert client.get(f"/links/{code}/stats").json()["clicks"] == 2


def test_link_is_persisted_in_sqlite(client, db_path):
    code = client.post("/links", json={"url": "https://example.com/"}).json()["code"]
    with sqlite3.connect(db_path) as conn:
        row = conn.execute("SELECT url, clicks FROM links WHERE code = ?", (code,)).fetchone()
    assert row == ("https://example.com/", 0)
