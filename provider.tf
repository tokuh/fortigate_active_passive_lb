terraform {
  backend "azurerm" {

  }
}

terraform {
  required_providers {
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 3.7"
    }

    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.58"
    }

    random = {
    source = "hashicorp/random"
    version = "~> 3.7"
    }
  }
}

provider "azurerm" {
  features {
    key_vault {
      #recover_soft_deleted_key_vaults = true
      #purge_soft_delete_on_destroy = false
}
  }

}