terraform {
  backend "s3" {
    bucket       = "gallery-terraform-state-890387920618"
    key          = "application/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
    kms_key_id   = "arn:aws:kms:us-east-1:890387920618:key/b0e8e534-8eeb-40c7-84b1-a1e84b11ab4d"
  }
}