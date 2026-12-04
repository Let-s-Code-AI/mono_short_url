# AGENTS.md

Odpowiadaj po polsku i zwięźle. Repo zawiera dwa niezależne projekty; nie mieszaj zmian między nimi:

- `api/`: płaski projekt FastAPI + SQLite (`main.py`, `config.py`, `db.py`), zarządzany przez `uv`.
- `azure-deploy/`: płaski root module Terraforma dla ograniczonej demonstracji Azure.

Przed zmianami przeczytaj odpowiednio `api/CLAUDE.md` albo `azure-deploy/CLAUDE.md`; zawierają ograniczenia bezpieczeństwa i synchronizacji instrukcji, których ten plik nie powtarza.

## API

Komendy uruchamiaj w `api/`:

```bash
uv sync
uv run python check.py
uv run ruff format . && uv run ruff check --fix .
uv run pytest tests/test_main.py::test_create_and_redirect --no-cov
uv run uvicorn main:app --reload
```

- `check.py` wykonuje kolejno Ruff lint, format check i cały pytest; CI używa tego samego skryptu. Pytest domyślnie wymusza 90% pokrycia gałęzi, więc do pojedynczego testu dodaj `--no-cov`.
- TestClient używaj jako context managera: dopiero `with TestClient(app)` uruchamia lifespan tworzący tabelę. Ustawienia są cache'owane; po zmianie env w teście wywołaj `get_settings.cache_clear()`.
- Nie ma migracji: `CREATE TABLE IF NOT EXISTS` nie zaktualizuje istniejącej bazy po zmianie `SCHEMA`.
- `api/Dockerfile` kopiuje moduły aplikacji jawnie. Nowy moduł dopisz do instrukcji `COPY`, inaczej testy lokalne przejdą, ale obraz nie wystartuje.
- Monitoring jest sprzężony z nazwą projektu Compose `short-url` oraz logfmt middleware w `main.py`. Zmiany pól/formatowania logów lub healthchecka uzgodnij z `monitoring/config.alloy` i dashboardem Grafany; uvicornowy access log jest celowo wyłączony.
- Nie czytaj `api/.env`, nie commituj baz `*.db`, zależności zmieniaj przez `uv add`/`uv remove`, nigdy ręcznie w `uv.lock`.

Pełny stos uruchamiaj z korzenia: `docker compose up -d --build` (API `:8000`, Grafana `:3000`). Główny Compose tylko dołącza `api/docker-compose.yml`.

## Terraform

Komendy uruchamiaj w `azure-deploy/`, po wczytaniu w bieżącej powłoce `source ~/.tf-training/studentNN.env`; nigdy nie czytaj ani nie wypisuj tego pliku lub zmiennych `ARM_*`/`TF_VAR_*`.

```bash
terraform init
terraform fmt -check -recursive -diff && terraform validate
terraform plan
python3 scripts/check.py
python3 scripts/check.py --fix
```

- `scripts/check.py` pomija brakujące narzędzia, a `validate` pomija bez istniejącego `.terraform/`; zielony wynik nie zawsze oznacza pełną kontrolę. Testów jednostkowych nie ma, więc pełna weryfikacja to fmt, validate i plan.
- Grupa zasobów już istnieje: zachowaj ją jako `data`, zasoby umieszczaj w niej, używaj `var.location`, dziedzicz jej tagi i nie usuwaj `resource_provider_registrations = "none"`. Wyjątkiem regionu jest activity-log alert z `location = "global"`.
- Pliki `*.tf.disabled` to celowo nieaktywne ćwiczenia. VM jest ograniczona do `Standard_B1s` i jednej sztuki; polityka może odrzucić drogie usługi dopiero podczas apply, mimo poprawnego planu.
- `terraform apply` i `terraform destroy` wymagają jawnej zgody użytkownika i nigdy nie mogą dostać `-auto-approve`.
- Lokalny `terraform.tfstate` jest celowo wersjonowany, a ręczny workflow CD commituje go także po częściowo nieudanym apply. Nie edytuj stanu ręcznie.

## Automatyzacja

- `.github/workflows/ci.yaml` ma globalny `working-directory: azure-deploy`; każdy job spoza Terraforma musi go jawnie nadpisać. Trivy raportuje, ale nie blokuje CI.
- CI API przypina uv `0.12.17` i Python 3.13 tak jak `api/Dockerfile` oraz devcontainer; aktualizuj te miejsca razem.
- Instrukcje istnieją równolegle dla Claude i Copilota. Przy zmianie zasad projektu sprawdź mapę synchronizacji w głównym `CLAUDE.md`.
