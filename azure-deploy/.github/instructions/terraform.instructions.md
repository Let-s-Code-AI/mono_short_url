---
name: 'Terraform demo'
description: 'Zasady pisania Terraforma w demo szkoleniowej Azure (RG, region, tagi, nazwy, VM).'
applyTo: '**/*.tf,**/*.tf.disabled'
---

# Zasady dla kodu Terraform

- Grupa zasobów **już istnieje**. Używaj `data "azurerm_resource_group" "main"`, nigdy `resource`.
- Wszystkie zasoby tworzysz w tej RG i w regionie z `var.location`. Nie wpisuj regionu na sztywno.
  Jedyny wyjątek: alert activity log, który ma `location = "global"`.
- Tagi bierz z RG: `tags = data.azurerm_resource_group.main.tags`.
- Nie zmieniaj `resource_provider_registrations = "none"` w `providers.tf`.
- VM: tylko `Standard_B1s`. Maksymalnie 1 VM naraz na kursanta.
- Nazwy storage account, Key Vault itp. muszą być globalnie unikalne. Dodaj losowy sufiks (`random_string`).
- Nie dodawaj zasobów z listy zakazanych: Azure Firewall, Bastion, VPN/ExpressRoute Gateway, Application Gateway,
  NAT Gateway, AKS, Databricks, Synapse, Cosmos DB, Cognitive Services, Front Door/CDN.
- Hasła, klucze i sekrety nigdy w kodzie. Używaj zmiennych z `sensitive = true`.
- Formatowanie: `terraform fmt`. Po edycji hook uruchamia `fmt` i `validate`, więc popraw błędy, które zgłosi.
