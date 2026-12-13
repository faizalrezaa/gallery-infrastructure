variable "enable_db_admin" {
  description = "Enable temporary database administration instance"
  type        = bool
  default     = false
}

resource "aws_instance" "db_admin" {
  count = var.enable_db_admin ? 1 : 0

  ami           = data.aws_ssm_parameter.al2023_ami.value
  instance_type = "t3.micro"

  subnet_id                   = aws_subnet.private_app[0].id
  associate_public_ip_address = false

  vpc_security_group_ids = [
    aws_security_group.db_admin.id
  ]

  iam_instance_profile = aws_iam_instance_profile.db_admin.name

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    volume_size           = 8
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  credit_specification {
    cpu_credits = "standard"
  }

  depends_on = [
    aws_route.private_app_internet,
    aws_route_table_association.private_app,
    aws_iam_role_policy.db_admin_ssm,
    aws_vpc_security_group_egress_rule.db_admin_https,
    aws_vpc_security_group_egress_rule.db_admin_to_database,
    aws_vpc_security_group_ingress_rule.database_from_admin
  ]

  tags = {
    Name    = "gallery-db-admin"
    Project = "film-gallery"
  }
}