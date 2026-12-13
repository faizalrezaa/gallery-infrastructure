resource "aws_autoscaling_group" "frontend" {
  name = "gallery-frontend-asg"

  min_size         = 1
  desired_capacity = 1
  max_size         = 2

  vpc_zone_identifier = aws_subnet.private_app[*].id

  target_group_arns = [
    aws_lb_target_group.frontend.arn
  ]

  health_check_type         = "ELB"
  health_check_grace_period = 600
  default_instance_warmup   = 300

  launch_template {
    id      = aws_launch_template.frontend.id
    version = aws_launch_template.frontend.latest_version
  }

  lifecycle {
    ignore_changes = [desired_capacity]
  }

  tag {
    key                 = "Name"
    value               = "gallery-frontend"
    propagate_at_launch = true
  }

  tag {
    key                 = "Project"
    value               = "film-gallery"
    propagate_at_launch = true
  }

  depends_on = [
    aws_lb_listener.https,
    aws_route.private_app_internet,
    aws_iam_role_policy.ecr_pull,
    aws_iam_role_policy.ssm_session,
    aws_iam_role_policy.cloudwatch_logs,

    aws_route_table_association.private_app,
    aws_vpc_security_group_egress_rule.frontend_https,
    aws_vpc_security_group_egress_rule.backend_https,
  ]
}

variable "enable_backend" {
  description = "Enable backend instances after database initialization"
  type        = bool
  default     = false
}

resource "aws_autoscaling_group" "backend" {
  name = "gallery-backend-asg"

  min_size         = var.enable_backend ? 1 : 0
  desired_capacity = var.enable_backend ? 1 : 0
  max_size         = var.enable_backend ? 2 : 0

  vpc_zone_identifier = aws_subnet.private_app[*].id

  target_group_arns = [
    aws_lb_target_group.backend.arn
  ]

  health_check_type         = "ELB"
  health_check_grace_period = 600
  default_instance_warmup   = 300

  launch_template {
    id      = aws_launch_template.backend.id
    version = aws_launch_template.backend.latest_version
  }

  tag {
    key                 = "Name"
    value               = "gallery-backend"
    propagate_at_launch = true
  }

  tag {
    key                 = "Project"
    value               = "film-gallery"
    propagate_at_launch = true
  }

  depends_on = [
    aws_lb_listener_rule.backend,
    aws_route.private_app_internet,
    aws_iam_role_policy.ecr_pull,
    aws_iam_role_policy.ssm_session,
    aws_iam_role_policy.cloudwatch_logs,
    aws_iam_role_policy.backend_ssm,
    aws_iam_role_policy.backend_s3,

    aws_route_table_association.private_app,
    aws_vpc_security_group_egress_rule.frontend_https,
    aws_vpc_security_group_egress_rule.backend_https,

    aws_vpc_security_group_egress_rule.backend_to_database,
    aws_vpc_security_group_ingress_rule.database_from_backend,
  ]
}