data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "frontend" {
  name               = "gallery-frontend-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json

  tags = {
    Project = "film-gallery"
  }
}

resource "aws_iam_role" "backend" {
  name               = "gallery-backend-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json

  tags = {
    Project = "film-gallery"
  }
}

data "aws_ecr_repository" "frontend" {
  name = "gallery-frontend"
}

data "aws_ecr_repository" "backend" {
  name = "gallery-backend"
}

resource "aws_iam_role_policy" "ecr_pull" {
  for_each = {
    frontend = {
      role = aws_iam_role.frontend.name
      arn  = data.aws_ecr_repository.frontend.arn
    }
    backend = {
      role = aws_iam_role.backend.name
      arn  = data.aws_ecr_repository.backend.arn
    }
  }

  name = "ecr-pull"
  role = each.value.role

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ecr:GetAuthorizationToken"]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer"
        ]
        Resource = each.value.arn
      }
    ]
  })
}

resource "aws_iam_role_policy" "ssm_session" {
  for_each = {
    frontend = aws_iam_role.frontend.name
    backend  = aws_iam_role.backend.name
  }

  name = "ssm-session-manager"
  role = each.value

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ssm:UpdateInstanceInformation"]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ssmmessages:CreateControlChannel",
          "ssmmessages:CreateDataChannel",
          "ssmmessages:OpenControlChannel",
          "ssmmessages:OpenDataChannel"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy" "backend_ssm" {
  name = "backend-parameter-access"
  role = aws_iam_role.backend.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = ["ssm:GetParameter"]
        Resource = [
          aws_ssm_parameter.db_app_password.arn,
          aws_ssm_parameter.jwt_secret.arn
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy" "backend_s3" {
  name = "backend-media-access"
  role = aws_iam_role.backend.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = "${aws_s3_bucket.media.arn}/*"
      }
    ]
  })
}

resource "aws_iam_role_policy" "cloudwatch_logs" {
  for_each = {
    frontend = {
      role = aws_iam_role.frontend.name
      arn  = aws_cloudwatch_log_group.frontend.arn
    }
    backend = {
      role = aws_iam_role.backend.name
      arn  = aws_cloudwatch_log_group.backend.arn
    }
  }

  name = "cloudwatch-logs"
  role = each.value.role

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "${each.value.arn}:log-stream:*"
      }
    ]
  })
}

resource "aws_iam_instance_profile" "frontend" {
  name = "gallery-frontend-profile"
  role = aws_iam_role.frontend.name
}

resource "aws_iam_instance_profile" "backend" {
  name = "gallery-backend-profile"
  role = aws_iam_role.backend.name
}

resource "aws_iam_role" "db_admin" {
  name               = "gallery-db-admin-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json

  tags = {
    Project = "film-gallery"
  }
}

resource "aws_iam_role_policy" "db_admin_ssm" {
  name = "ssm-session-manager"
  role = aws_iam_role.db_admin.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ssm:UpdateInstanceInformation",
          "ssmmessages:CreateControlChannel",
          "ssmmessages:CreateDataChannel",
          "ssmmessages:OpenControlChannel",
          "ssmmessages:OpenDataChannel"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_instance_profile" "db_admin" {
  name = "gallery-db-admin-profile"
  role = aws_iam_role.db_admin.name
}