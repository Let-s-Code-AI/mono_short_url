---
name: triage
description: Analiza logów usługi Compose z ostatnich 30 minut i przyczyna
argument-hint: [usluga]
allowed-tools: Bash(docker compose logs *) Bash(docker compose ps *)
---
Przeanalizuj logi usługi $ARGUMENTS (pusty argument = wszystkie usługi). System opisany w `api/CLAUDE.md`:
stos `short-url` z korzenia repo: api (FastAPI), loki, alloy, grafana.

## Stan i logi
!`docker compose ps`
!`docker compose logs --since 30m $ARGUMENTS 2>&1 | grep -Ev 'INFO:|level=info' | tail -n 500`

Wskaż pierwszą linię problemu (cytat), przyczynę i 3 polecenia do odczytu.
Jeśli po odfiltrowaniu nie ma wpisów, napisz, że w ostatnich 30 minutach nie ma problemów.
Nie zatrzymuj ani nie restartuj usług. Odpowiadaj po polsku, zwięźle.
