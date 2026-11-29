---
name: plan-review
description: Uruchamia terraform plan i oddaje go do recenzji subagentowi tf-reviewer (zgodność z demo, koszt, bezpieczeństwo).
disable-model-invocation: true
---

## Instrukcje

1. Uruchom w terminalu: `terraform plan -no-color -input=false 2>&1 | head -400`.
   Nie uruchamiaj żadnej innej komendy `terraform` poza `plan`.
2. Jeśli plan zakończył się błędem, wyjaśnij przyczynę i zaproponuj poprawkę. Nie uruchamiaj `apply`.
3. W przeciwnym razie przekaż cały wynik planu subagentowi `tf-reviewer` (użyj go jako subagenta) i pokaż jego werdykt bez skracania.
   Jeśli subagent jest niedostępny, zrób recenzję sam według tej samej listy: zgodność z demo, koszt, bezpieczeństwo, higiena.
4. Zakończ jednym zdaniem: bezpieczne do apply albo wymaga poprawek (jakich). Nie uruchamiaj `terraform apply`. Decyzję podejmuje użytkownik.
