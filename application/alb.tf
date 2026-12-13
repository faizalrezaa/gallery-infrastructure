resource "aws_lb" "main" {
  name               = "gallery-alb"
  internal           = false
  load_balancer_type = "application"

  security_groups = [aws_security_group.alb.id]
  subnets         = aws_subnet.public[*].id

  enable_deletion_protection = false
  drop_invalid_header_fields = true

  tags = {
    Name    = "gallery-alb"
    Project = "film-gallery"
  }
}