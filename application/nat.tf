variable "enable_nat_gateway" {
  description = "Enable NAT Gateway for private application subnets"
  type        = bool
  default     = true
}

resource "aws_eip" "nat" {
  count = var.enable_nat_gateway ? 1 : 0

  domain = "vpc"

  tags = {
    Name    = "gallery-nat-eip"
    Project = "film-gallery"
  }
}

resource "aws_nat_gateway" "main" {
  count = var.enable_nat_gateway ? 1 : 0

  allocation_id = aws_eip.nat[0].id
  subnet_id     = aws_subnet.public[0].id

  depends_on = [aws_internet_gateway.main]

  tags = {
    Name    = "gallery-nat"
    Project = "film-gallery"
  }
}