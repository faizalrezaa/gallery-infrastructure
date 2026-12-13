terraform {
  backend "s3" {
    bucket       = "gallery-terraform-state-890387920618"
    key          = "foundation/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}