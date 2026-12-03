#!/usr/bin/env bash
# Uruchamiany raz po utworzeniu kontenera. Nie wypisuje zmiennych środowiskowych.
set -euo pipefail

cd "$(dirname "$0")/.."

# świeże wolumeny należą do roota
sudo chown -R "$(id -u):$(id -g)" "$HOME/.claude" api/.venv

# jq jest potrzebny hookom Claude Code
if ! command -v jq >/dev/null 2>&1; then
  sudo apt-get update -qq
  sudo apt-get install -y -qq jq
fi

# ta sama wersja uv co w api/Dockerfile
pipx install uv==0.12.17
(cd api && uv sync --locked)

# ruff, klucz SSH i terraform init
bash azure-deploy/.devcontainer/post-create.sh

echo "Claude Code: uruchom 'claude' w katalogu api/ albo azure-deploy/ (tam są ustawienia i hooki)."
