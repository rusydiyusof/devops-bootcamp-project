# VPC
resource "aws_vpc" "devops_vpc" {
  cidr_block = "10.0.0.0/24"
  tags = {
    Name = "devops-vpc"
  }
}

# SUBNETS
resource "aws_subnet" "devops_public_subnet" {
  vpc_id                  = aws_vpc.devops_vpc.id
  cidr_block              = "10.0.0.0/25"
  availability_zone       = "ap-southeast-1a"
  map_public_ip_on_launch = true
  tags = {
    Name = "devops-public-subnet"
  }
}

resource "aws_subnet" "devops_private_subnet" {
  vpc_id                  = aws_vpc.devops_vpc.id
  cidr_block              = "10.0.0.128/25"
  availability_zone       = "ap-southeast-1a"
  map_public_ip_on_launch = false

  tags = {
    Name = "devops-private-subnet"
  }
}

# ROUTE TABLES
resource "aws_route_table" "devops_public_route" {
  vpc_id = aws_vpc.devops_vpc.id
  tags = {
    Name = "devops-public-route"
  }
}

resource "aws_route_table" "devops_private_route" {
  vpc_id = aws_vpc.devops_vpc.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.devops_ngw.id # route to reach SSM
  }
  tags = {
    Name = "devops-private-route"
  }
}

# EIP
data "aws_eip" "web_server_eip" {
  tags = {
    Name = "web-server-eip"
  }
}

resource "aws_eip_association" "web_server_eip_association" {
  instance_id   = aws_instance.web_server.id
  allocation_id = data.aws_eip.web_server_eip.id
  depends_on    = [aws_internet_gateway.devops_igw]
}

# NAT
resource "aws_eip" "nat_gateway_eip" {
  domain     = "vpc"
  depends_on = [aws_internet_gateway.devops_igw]
  tags = {
    Name = "nat-gateway-eip"
  }
}

# GATEWAY
resource "aws_internet_gateway" "devops_igw" {
  vpc_id = aws_vpc.devops_vpc.id
  tags = {
    Name = "devops-igw"
  }
}

resource "aws_nat_gateway" "devops_ngw" {
  subnet_id     = aws_subnet.devops_public_subnet.id
  allocation_id = aws_eip.nat_gateway_eip.id
  tags = {
    Name = "devops-ngw"
  }
}

# RTA
resource "aws_route_table_association" "devops_public_rta" {
  subnet_id      = aws_subnet.devops_public_subnet.id
  route_table_id = aws_route_table.devops_public_route.id
}

resource "aws_route_table_association" "devops_private_rta" {
  subnet_id      = aws_subnet.devops_private_subnet.id
  route_table_id = aws_route_table.devops_private_route.id
}


resource "aws_route" "devops_public_route" {
  route_table_id         = aws_route_table.devops_public_route.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.devops_igw.id
}


