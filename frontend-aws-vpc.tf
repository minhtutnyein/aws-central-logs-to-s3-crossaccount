data "aws_availability_zones" "frontend_available" {
  provider = aws.frontend
  state    = "available"
  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

resource "aws_vpc" "frontend_vpc" {
  provider             = aws.frontend
  cidr_block           = var.frontend_vpc_address_space
  enable_dns_hostnames = true

  tags = {
    Name = "${var.frontend_prefix}-vpc"
    # environment = "${var.frontend_environment}"
  }
}

#############################################################
# Private Subnets & Private Route Tables
#############################################################

resource "aws_subnet" "frontend_private_subnet01" {
  provider          = aws.frontend
  vpc_id            = aws_vpc.frontend_vpc.id
  cidr_block        = var.frontend_private_subnet_cidr[0]
  availability_zone = data.aws_availability_zones.frontend_available.names[0]

  tags = {
    Name = "${var.frontend_prefix}-private-subnet01-${var.frontend_aws_region}"
  }
}

resource "aws_subnet" "frontend_private_subnet02" {
  provider          = aws.frontend
  vpc_id            = aws_vpc.frontend_vpc.id
  cidr_block        = var.frontend_private_subnet_cidr[1]
  availability_zone = data.aws_availability_zones.frontend_available.names[1]

  tags = {
    Name = "${var.frontend_prefix}-private-subnet02-${var.frontend_aws_region}"
  }
}

resource "aws_subnet" "frontend_private_subnet03" {
  provider          = aws.frontend
  vpc_id            = aws_vpc.frontend_vpc.id
  cidr_block        = var.frontend_private_subnet_cidr[2]
  availability_zone = data.aws_availability_zones.frontend_available.names[2]

  tags = {
    Name = "${var.frontend_prefix}-private-subnet03-${var.frontend_aws_region}"
  }
}

resource "aws_route_table" "frontend_private_rtb01" {
  provider = aws.frontend
  vpc_id   = aws_vpc.frontend_vpc.id

  tags = {
    Name = "${var.frontend_prefix}-private-rtb01"
  }
}

resource "aws_route_table_association" "frontend_private_subnet01_association" {
  provider       = aws.frontend
  subnet_id      = aws_subnet.frontend_private_subnet01.id
  route_table_id = aws_route_table.frontend_private_rtb01.id
}

resource "aws_route_table" "frontend_private_rtb02" {
  provider = aws.frontend
  vpc_id   = aws_vpc.frontend_vpc.id

  tags = {
    Name = "${var.frontend_prefix}-private-rtb02"
  }
}

resource "aws_route_table_association" "frontend_private_subnet02_association" {
  provider       = aws.frontend
  subnet_id      = aws_subnet.frontend_private_subnet02.id
  route_table_id = aws_route_table.frontend_private_rtb02.id
}

resource "aws_route_table" "frontend_private_rtb03" {
  provider = aws.frontend
  vpc_id   = aws_vpc.frontend_vpc.id

  tags = {
    Name = "${var.frontend_prefix}-private-rtb03"
  }
}

resource "aws_route_table_association" "frontend_private_subnet03_association" {
  provider       = aws.frontend
  subnet_id      = aws_subnet.frontend_private_subnet03.id
  route_table_id = aws_route_table.frontend_private_rtb03.id
}