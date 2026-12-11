terraform {
  required_version = ">= 1.6.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "azurerm" {
  features {}
}

variable "name_prefix" {
  description = "Prefix for the lab resource group and AKS cluster."
  type        = string
  default     = "aks-devsecops-lab"
  validation {
    condition     = can(regex("^[a-z0-9-]{3,20}$", var.name_prefix))
    error_message = "name_prefix must contain 3 to 20 lowercase letters, numbers, or hyphens."
  }
}

variable "location" {
  description = "Azure region for the lab resources."
  type        = string
  default     = "eastus2"
}

variable "node_vm_size" {
  description = "AKS node VM size; verify region availability and pricing."
  type        = string
  default     = "Standard_D2s_v5"
}

variable "node_count" {
  description = "Number of AKS system nodes for this lab."
  type        = number
  default     = 1
  validation {
    condition     = var.node_count >= 1 && var.node_count <= 3
    error_message = "node_count must be between 1 and 3."
  }
}

resource "random_string" "dns_suffix" {
  length  = 5
  special = false
  upper   = false
}

resource "azurerm_resource_group" "lab" {
  name     = "${var.name_prefix}-rg"
  location = var.location
}

resource "azurerm_kubernetes_cluster" "lab" {
  name                = "${var.name_prefix}-aks"
  location            = azurerm_resource_group.lab.location
  resource_group_name = azurerm_resource_group.lab.name
  dns_prefix          = "${var.name_prefix}-${random_string.dns_suffix.result}"
  node_resource_group = "${var.name_prefix}-nodes-rg"

  default_node_pool {
    name       = "system"
    node_count = var.node_count
    vm_size    = var.node_vm_size
    type       = "VirtualMachineScaleSets"
  }
  identity {
    type = "SystemAssigned"
  }
  role_based_access_control_enabled = true
}

output "resource_group_name" {
  value       = azurerm_resource_group.lab.name
  description = "Resource group containing the AKS lab."
}
output "cluster_name" {
  value       = azurerm_kubernetes_cluster.lab.name
  description = "AKS cluster name."
}
