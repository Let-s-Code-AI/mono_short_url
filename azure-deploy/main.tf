data "azurerm_resource_group" "main" {
  name = var.resource_group_name
}

output "resource_group" {
  description = "Nazwa grupy zasobów, w której działa demo."
  value       = data.azurerm_resource_group.main.name
}
