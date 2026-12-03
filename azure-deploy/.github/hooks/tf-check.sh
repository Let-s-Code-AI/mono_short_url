#!/usr/bin/env bash
# postToolUse: po zmianie pliku .tf robi `terraform fmt` i `validate`.
# Przy błędzie zwraca JSON z additionalContext, żeby agent sam poprawił kod.
# Wymaga jq; bez niego hook po prostu nic nie robi.
# Reaguje tylko na narzędzia edycji (nazwa zawiera edit/create/write/replace/insert/patch)
# i tylko na pliki .tf z argumentów wywołania (nie z wyniku narzędzia).

command -v jq >/dev/null 2>&1 || exit 0

input=$(cat)

tool=$(jq -r '.toolName // .tool_name // empty' <<<"$input" 2>/dev/null)
grep -Eiq 'edit|create|write|replace|insert|patch' <<<"$tool" || exit 0

# Argumenty mogą przyjść jako obiekt albo jako tekst z JSON-em.
args=$(jq -r '(.toolArgs // .tool_input // empty) | if type == "string" then . else tojson end' <<<"$input" 2>/dev/null)
files=$(grep -oE '[^"\\[:space:],:]+\.tf' <<<"$args" | sort -u)
[[ -n "$files" ]] || exit 0

cd "$(dirname "$0")/../.." || exit 0

report() {
  jq -n --arg msg "$1" '{additionalContext: $msg}'
}

names=""
while IFS= read -r f; do
  [[ -f "$f" ]] || continue
  terraform fmt "$f" >/dev/null 2>&1
  names+="${f##*/} "
done <<<"$files"
[[ -n "$names" ]] || exit 0
names=${names% }

if [[ ! -d .terraform ]]; then
  report "Nie uruchomiono jeszcze 'terraform init', więc nie da się zwalidować zmian w ${names}. Uruchom 'terraform init'."
  exit 0
fi

if ! out=$(terraform validate -no-color 2>&1); then
  report "terraform validate zgłasza błędy po edycji ${names}. Popraw je:
${out}"
fi

exit 0
