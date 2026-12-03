#!/usr/bin/env bash
# preToolUse: blokuje niebezpieczne wywołania (odpowiednik `deny` z .claude/settings.json).
#  - `terraform apply|destroy` z -auto-approve
#  - komendy powłoki: az login/role/policy/..., terraform state rm/push, force-unlock, printenv/env
#  - jakiekolwiek użycie ~/.tf-training (poza narzędziami do edycji plików)
# Deny = exit 2 + JSON {"permissionDecision":"deny",...} na stdout, powód na stderr.
#
# Celowo bez jq i bez zależności od nazw pól payloadu (nazwy argumentów narzędzi nie są
# udokumentowane): dopasowuje surowy tekst wywołania. Daje fałszywe alarmy, gdy takie
# słowa są w treści heredoca. Nazwa narzędzia służy tylko do zawężenia reguł do powłoki.

input=$(cat)

tool=$(grep -oE '"(toolName|tool_name)"[[:space:]]*:[[:space:]]*"[^"]*"' <<<"$input" | head -n1 | sed -E 's/.*:[[:space:]]*"([^"]*)"/\1/')

deny() {
  echo "Zablokowano: $1" >&2
  printf '{"permissionDecision":"deny","permissionDecisionReason":"%s"}\n' "$1"
  exit 2
}

is_shell=0
if [[ -z "$tool" ]] || grep -Eiq 'bash|powershell|shell|terminal|exec|command' <<<"$tool"; then
  is_shell=1
fi

is_edit=0
if grep -Eiq 'edit|create|write|replace|insert|patch' <<<"$tool"; then
  is_edit=1
fi

# Granica słowa dla komend: znak niebędący częścią nazwy albo koniec tekstu.
end='([^[:alnum:]_-]|$)'

if ((is_shell)); then
  if grep -Eq 'terraform[[:space:]]+(apply|destroy)' <<<"$input" &&
    grep -Eq -e '-auto-approve' <<<"$input"; then
    deny "apply/destroy z -auto-approve jest niedozwolone na szkoleniu. Uruchom to samo polecenie bez tej flagi, a użytkownik zatwierdzi je sam."
  fi

  if grep -Eq "az[[:space:]]+(login|logout|role|policy|ad|provider|lock)${end}|az[[:space:]]+account[[:space:]]+set${end}|az[[:space:]]+group[[:space:]]+(create|delete)${end}" <<<"$input"; then
    deny "komenda az poza uprawnieniami demo (login/logout/account set/role/policy/ad/provider/lock/group create|delete)."
  fi

  if grep -Eq "terraform[[:space:]]+state[[:space:]]+(rm|push)${end}|terraform[[:space:]]+force-unlock${end}" <<<"$input"; then
    deny "terraform state rm/push i force-unlock są niedozwolone na szkoleniu."
  fi

  # printenv / env jako samodzielna komenda (początek polecenia lub po ; & | ( ), nie jako część innego słowa.
  if grep -Eq '(^|["'"'"';&|(]|\\n)[[:space:]]*(printenv|env)([[:space:]"'"'"';&|)\\]|$)' <<<"$input"; then
    deny "printenv/env mogłyby wypisać poświadczenia. Nie wypisuj zmiennych środowiskowych."
  fi
fi

if ! ((is_edit)) && grep -Fq '.tf-training' <<<"$input"; then
  deny "katalog ~/.tf-training zawiera poświadczenia. Kursant wczytuje go sam (source) przed uruchomieniem edytora."
fi

exit 0
