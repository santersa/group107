terraform {
  backend "oci" {
    key = "dev/terraform.tfstate"
  }
}
