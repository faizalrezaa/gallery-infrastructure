resource "aws_iam_role" "infrastructure_plan" {
  name = "gallery-infrastructure-plan"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Federated = aws_iam_openid_connect_provider.github.arn
      }

      Action = "sts:AssumeRoleWithWebIdentity"

      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"

          "token.actions.githubusercontent.com:sub" = "repo:${var.github_owner}@${var.github_owner_id}/gallery-infrastructure@1494660486:ref:refs/heads/${var.github_branch}"
        }
      }
    }]
  })

  tags = {
    Project   = "Film Gallery"
    ManagedBy = "Terraform"
    Purpose   = "Infrastructure CI"
  }
}

resource "aws_iam_role_policy" "infrastructure_state" {
  name = "terraform-remote-state"
  role = aws_iam_role.infrastructure_plan.name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid      = "ListStateBucket"
        Effect   = "Allow"
        Action   = "s3:ListBucket"
        Resource = "arn:aws:s3:::gallery-terraform-state-890387920618"

        Condition = {
          StringLike = {
            "s3:prefix" = [
              "foundation/*",
              "application/*"
            ]
          }
        }
      },
      {
        Sid    = "ReadTerraformState"
        Effect = "Allow"
        Action = "s3:GetObject"

        Resource = [
          "arn:aws:s3:::gallery-terraform-state-890387920618/foundation/terraform.tfstate",
          "arn:aws:s3:::gallery-terraform-state-890387920618/application/terraform.tfstate"
        ]
      },
      {
        Sid    = "ManageStateLock"
        Effect = "Allow"

        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]

        Resource = [
          "arn:aws:s3:::gallery-terraform-state-890387920618/foundation/terraform.tfstate.tflock",
          "arn:aws:s3:::gallery-terraform-state-890387920618/application/terraform.tfstate.tflock"
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy" "infrastructure_read" {
  name = "terraform-resource-read"
  role = aws_iam_role.infrastructure_plan.name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "ReadECR"
        Effect = "Allow"

        Action = [
          "ecr:DescribeRepositories",
          "ecr:GetLifecyclePolicy",
          "ecr:ListTagsForResource"
        ]

        Resource = [
          for repo in aws_ecr_repository.app : repo.arn
        ]
      },
      {
        Sid    = "ReadIAMRoles"
        Effect = "Allow"

        Action = [
          "iam:GetRole",
          "iam:GetRolePolicy",
          "iam:ListRolePolicies",
          "iam:ListAttachedRolePolicies",
          "iam:ListInstanceProfilesForRole",
          "iam:ListRoleTags"
        ]

        Resource = concat(
          [for role in aws_iam_role.ci : role.arn],
          [aws_iam_role.infrastructure_plan.arn]
        )
      },
      {
        Sid    = "ReadOIDCProvider"
        Effect = "Allow"

        Action = [
          "iam:GetOpenIDConnectProvider",
          "iam:ListOpenIDConnectProviderTags"
        ]

        Resource = aws_iam_openid_connect_provider.github.arn
      }
    ]
  })
}

resource "aws_iam_role_policy" "infrastructure_kms" {
  name = "terraform-state-kms"
  role = aws_iam_role.infrastructure_plan.name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "UseTerraformStateKey"
        Effect = "Allow"

        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey"
        ]

        Resource = "arn:aws:kms:us-east-1:890387920618:key/b0e8e534-8eeb-40c7-84b1-a1e84b11ab4d"

        Condition = {
          StringEquals = {
            "kms:ViaService" = "s3.us-east-1.amazonaws.com"
          }
        }
      }
    ]
  })
}