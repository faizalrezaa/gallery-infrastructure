variable "domain_name" {
  description = "Gallery application domain"
  type        = string
  default     = "gallery.frlabs.my.id"
}

resource "aws_acm_certificate" "main" {
  domain_name       = var.domain_name
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name    = "gallery-certificate"
    Project = "film-gallery"
  }
}

resource "aws_acm_certificate_validation" "main" {
  certificate_arn = aws_acm_certificate.main.arn

  validation_record_fqdns = [
    for dvo in aws_acm_certificate.main.domain_validation_options :
    dvo.resource_record_name
  ]

  timeouts {
    create = "45m"
  }
}