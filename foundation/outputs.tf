output "ecr_repository_urls" {
  description = "ECR repository URLs for application images"

  value = {
    for name, repo in aws_ecr_repository.app :
    name => repo.repository_url
  }
}
output "ci_role_arns" {
  description = "IAM Role ARNs for GitHub Actions CI"

  value = {
    for name, role in aws_iam_role.ci :
    name => role.arn
  }
}

output "github_oidc_provider_arn" {
  description = "GitHub OIDC Provider ARN"

  value = aws_iam_openid_connect_provider.github.arn
}

output "infrastructure_plan_role_arn" {
  description = "IAM Role ARN for infrastructure CI"
  value       = aws_iam_role.infrastructure_plan.arn
}