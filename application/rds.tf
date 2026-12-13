variable "db_password" {
  description = "PostgreSQL master password"
  type        = string
  sensitive   = true
  ephemeral   = true
}

resource "aws_db_instance" "main" {
  identifier = "gallery-postgres"

  engine         = "postgres"
  engine_version = "16"
  instance_class = "db.t4g.micro"

  allocated_storage     = 20
  max_allocated_storage = 50
  storage_type          = "gp3"
  storage_encrypted     = true

  db_name     = "gallery"
  username    = "gallery_admin"
  password_wo = var.db_password

  password_wo_version = 1

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.database.id]

  publicly_accessible = false
  multi_az            = false

  backup_retention_period    = 7
  auto_minor_version_upgrade = true
  copy_tags_to_snapshot      = true

  deletion_protection = true
  skip_final_snapshot = false

  final_snapshot_identifier = "gallery-postgres-final"

  tags = {
    Name    = "gallery-postgres"
    Project = "film-gallery"
  }
}