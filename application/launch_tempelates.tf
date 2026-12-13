resource "aws_launch_template" "frontend" {
  name_prefix   = "gallery-frontend-"
  image_id      = data.aws_ssm_parameter.al2023_ami.value
  instance_type = var.frontend_instance_type

  update_default_version = true

  iam_instance_profile {
    name = aws_iam_instance_profile.frontend.name
  }

  network_interfaces {
    associate_public_ip_address = false
    security_groups             = [aws_security_group.frontend.id]
    delete_on_termination       = true
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_size           = 20
      volume_type           = "gp3"
      encrypted             = true
      delete_on_termination = true
    }
  }

  credit_specification {
    cpu_credits = "standard"
  }

  user_data = base64encode(templatefile(
    "${path.module}/scripts/frontend.sh.tftpl",
    {
      region    = "us-east-1"
      registry  = split("/", data.aws_ecr_repository.frontend.repository_url)[0]
      image     = "${data.aws_ecr_repository.frontend.repository_url}:${var.frontend_image_tag}"
      log_group = aws_cloudwatch_log_group.frontend.name
    }
  ))

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name    = "gallery-frontend"
      Project = "film-gallery"
    }
  }

  tag_specifications {
    resource_type = "volume"

    tags = {
      Name    = "gallery-frontend-volume"
      Project = "film-gallery"
    }
  }
}

resource "aws_launch_template" "backend" {
  name_prefix   = "gallery-backend-"
  image_id      = data.aws_ssm_parameter.al2023_ami.value
  instance_type = var.backend_instance_type

  update_default_version = true

  iam_instance_profile {
    name = aws_iam_instance_profile.backend.name
  }

  network_interfaces {
    associate_public_ip_address = false
    security_groups             = [aws_security_group.backend.id]
    delete_on_termination       = true
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_size           = 20
      volume_type           = "gp3"
      encrypted             = true
      delete_on_termination = true
    }
  }

  credit_specification {
    cpu_credits = "standard"
  }

  user_data = base64encode(templatefile(
    "${path.module}/scripts/backend.sh.tftpl",
    {
      region                = "us-east-1"
      registry              = split("/", data.aws_ecr_repository.backend.repository_url)[0]
      image                 = "${data.aws_ecr_repository.backend.repository_url}:${var.backend_image_tag}"
      log_group             = aws_cloudwatch_log_group.backend.name
      db_host               = aws_db_instance.main.address
      db_name               = aws_db_instance.main.db_name
      db_username           = "gallery_app"
      db_password_parameter = aws_ssm_parameter.db_app_password.name
      jwt_secret_parameter  = aws_ssm_parameter.jwt_secret.name
      s3_bucket             = aws_s3_bucket.media.bucket
    }
  ))

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name    = "gallery-backend"
      Project = "film-gallery"
    }
  }

  tag_specifications {
    resource_type = "volume"

    tags = {
      Name    = "gallery-backend-volume"
      Project = "film-gallery"
    }
  }
}