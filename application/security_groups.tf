resource "aws_security_group" "alb" {
  name        = "gallery-alb-sg"
  description = "Security group for public application load balancer"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name    = "gallery-alb-sg"
    Project = "film-gallery"
  }
}

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  security_group_id = aws_security_group.alb.id

  description = "Allow inbound HTTP"
  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "tcp"
  from_port   = 80
  to_port     = 80
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  security_group_id = aws_security_group.alb.id

  description = "Allow inbound HTTPS"
  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443
}

resource "aws_security_group" "frontend" {
  name        = "gallery-frontend-sg"
  description = "Security group for frontend instances"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name    = "gallery-frontend-sg"
    Project = "film-gallery"
  }
}

resource "aws_vpc_security_group_ingress_rule" "frontend_from_alb" {
  security_group_id            = aws_security_group.frontend.id
  referenced_security_group_id = aws_security_group.alb.id

  description = "Allow frontend traffic from ALB"
  ip_protocol = "tcp"
  from_port   = 3000
  to_port     = 3000
}

resource "aws_vpc_security_group_egress_rule" "alb_to_frontend" {
  security_group_id            = aws_security_group.alb.id
  referenced_security_group_id = aws_security_group.frontend.id

  description = "Allow ALB to reach frontend"
  ip_protocol = "tcp"
  from_port   = 3000
  to_port     = 3000
}

resource "aws_security_group" "backend" {
  name        = "gallery-backend-sg"
  description = "Security group for backend instances"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name    = "gallery-backend-sg"
    Project = "film-gallery"
  }
}

resource "aws_vpc_security_group_ingress_rule" "backend_from_alb" {
  security_group_id            = aws_security_group.backend.id
  referenced_security_group_id = aws_security_group.alb.id

  description = "Allow backend traffic from ALB"
  ip_protocol = "tcp"
  from_port   = 8080
  to_port     = 8080
}

resource "aws_vpc_security_group_egress_rule" "alb_to_backend" {
  security_group_id            = aws_security_group.alb.id
  referenced_security_group_id = aws_security_group.backend.id

  description = "Allow ALB to reach backend"
  ip_protocol = "tcp"
  from_port   = 8080
  to_port     = 8080
}

resource "aws_security_group" "database" {
  name        = "gallery-database-sg"
  description = "Security group for PostgreSQL database"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name    = "gallery-database-sg"
    Project = "film-gallery"
  }
}

resource "aws_vpc_security_group_ingress_rule" "database_from_backend" {
  security_group_id            = aws_security_group.database.id
  referenced_security_group_id = aws_security_group.backend.id

  description = "Allow PostgreSQL traffic from backend"
  ip_protocol = "tcp"
  from_port   = 5432
  to_port     = 5432
}

resource "aws_vpc_security_group_egress_rule" "backend_to_database" {
  security_group_id            = aws_security_group.backend.id
  referenced_security_group_id = aws_security_group.database.id

  description = "Allow backend to reach PostgreSQL"
  ip_protocol = "tcp"
  from_port   = 5432
  to_port     = 5432
}

resource "aws_vpc_security_group_egress_rule" "frontend_https" {
  security_group_id = aws_security_group.frontend.id

  description = "Allow outbound HTTPS for AWS services and updates"
  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443
}

resource "aws_vpc_security_group_egress_rule" "backend_https" {
  security_group_id = aws_security_group.backend.id

  description = "Allow outbound HTTPS for AWS services and updates"
  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443
}

resource "aws_security_group" "db_admin" {
  name        = "gallery-db-admin-sg"
  description = "Temporary database administration access"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name    = "gallery-db-admin-sg"
    Project = "film-gallery"
  }
}

resource "aws_vpc_security_group_egress_rule" "db_admin_https" {
  security_group_id = aws_security_group.db_admin.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

resource "aws_vpc_security_group_egress_rule" "db_admin_to_database" {
  security_group_id            = aws_security_group.db_admin.id
  referenced_security_group_id = aws_security_group.database.id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
}

resource "aws_vpc_security_group_ingress_rule" "database_from_admin" {
  security_group_id            = aws_security_group.database.id
  referenced_security_group_id = aws_security_group.db_admin.id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
}