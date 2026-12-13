resource "aws_ssm_parameter" "db_password" {
  name        = "/gallery/database/master/password"
  description = "PostgreSQL master password"

  type = "SecureString"
  tier = "Standard"

  value_wo         = var.db_password
  value_wo_version = 1

  tags = {
    Project = "film-gallery"
  }
}

variable "db_app_password" {
  description = "PostgreSQL application user password"
  type        = string
  sensitive   = true
  ephemeral   = true
}

resource "aws_ssm_parameter" "db_app_password" {
  name        = "/gallery/database/app/password"
  description = "PostgreSQL application user password"

  type = "SecureString"
  tier = "Standard"

  value_wo         = var.db_app_password
  value_wo_version = 1

  tags = {
    Project = "film-gallery"
  }
}

variable "jwt_secret" {
  description = "Backend JWT signing secret"
  type        = string
  sensitive   = true
  ephemeral   = true
}

resource "aws_ssm_parameter" "jwt_secret" {
  name             = "/gallery/backend/jwt-secret"
  description      = "JWT signing secret for gallery backend"
  type             = "SecureString"
  tier             = "Standard"
  value_wo         = var.jwt_secret
  value_wo_version = 1

  tags = {
    Project = "film-gallery"
  }
}