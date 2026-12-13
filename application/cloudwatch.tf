resource "aws_cloudwatch_log_group" "frontend" {
  name              = "/gallery/frontend"
  retention_in_days = 7

  tags = {
    Project = "film-gallery"
  }
}

resource "aws_cloudwatch_log_group" "backend" {
  name              = "/gallery/backend"
  retention_in_days = 7

  tags = {
    Project = "film-gallery"
  }
}