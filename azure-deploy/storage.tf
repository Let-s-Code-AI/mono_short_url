resource "azurerm_storage_account" "logs" {
  # Nazwa globalnie unikalna: losowy sufiks z security.tf.
  name                            = "stlogs${random_string.suffix.result}"
  resource_group_name             = data.azurerm_resource_group.main.name
  location                        = var.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  tags                            = data.azurerm_resource_group.main.tags
}

resource "azurerm_storage_container" "logs" {
  name                  = "logs"
  storage_account_id    = azurerm_storage_account.logs.id
  container_access_type = "private"
}

output "logs_storage_account_name" {
  description = "Nazwa storage account na logi."
  value       = azurerm_storage_account.logs.name
}
