output "acm_validation_records" {
  description = "DNS records required for ACM validation"

  value = [
    for dvo in aws_acm_certificate.main.domain_validation_options : {
      name  = dvo.resource_record_name
      type  = dvo.resource_record_type
      value = dvo.resource_record_value
    }
  ]
}

output "application_url" {
  description = "Public application URL"
  value       = "https://${var.domain_name}"
}

output "alb_dns_name" {
  description = "ALB DNS name for Cloudflare CNAME"
  value       = aws_lb.main.dns_name
}

output "rds_endpoint" {
  description = "Private PostgreSQL endpoint"
  value       = aws_db_instance.main.address
}

output "media_bucket_name" {
  description = "S3 media bucket name"
  value       = aws_s3_bucket.media.bucket
}

output "db_admin_instance_id" {
  description = "Temporary database administration instance ID"
  value       = try(aws_instance.db_admin[0].id, null)
}

output "frontend_asg_name" {
  value = aws_autoscaling_group.frontend.name
}

output "backend_asg_name" {
  value = aws_autoscaling_group.backend.name
}