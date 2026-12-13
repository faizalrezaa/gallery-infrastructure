resource "aws_kms_key" "terraform_state" {
  description             = "Encryption key for Film Gallery Terraform state"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  lifecycle {
    prevent_destroy = true
  }

  tags = {
    Project   = "Film Gallery"
    ManagedBy = "Terraform"
    Purpose   = "Terraform State Encryption"
  }
}

resource "aws_kms_alias" "terraform_state" {
  name          = "alias/gallery-terraform-state"
  target_key_id = aws_kms_key.terraform_state.key_id
}