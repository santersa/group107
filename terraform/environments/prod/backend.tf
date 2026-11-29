terraform {
  backend "oci" {
    key = "prod/terraform.tfstate"
  }
}
