resource "aws_db_subnet_group" "main" {
  name        = "gallery-db-subnet-group"
  description = "Isolated subnets for PostgreSQL database"

  subnet_ids = aws_subnet.isolated_db[*].id

  tags = {
    Name    = "gallery-db-subnet-group"
    Project = "film-gallery"
  }
}