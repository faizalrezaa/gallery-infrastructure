resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name    = "gallery-public-rt"
    Project = "film-gallery"
  }
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.main.id
}

resource "aws_route_table" "private_app" {
  count = 2

  vpc_id = aws_vpc.main.id

  tags = {
    Name    = "gallery-private-app-rt-${count.index + 1}"
    Project = "film-gallery"
  }
}

resource "aws_route_table" "isolated_db" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name    = "gallery-isolated-db-rt"
    Project = "film-gallery"
  }
}

resource "aws_route" "private_app_internet" {
  count = var.enable_nat_gateway ? 2 : 0

  route_table_id         = aws_route_table.private_app[count.index].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.main[0].id
}