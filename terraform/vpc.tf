# VPC
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr           #172.16.0.0/16 from diagram
  enable_dns_support   = true                    #needed for EKS and RDS hostnames to resolve
  enable_dns_hostnames = true                    #needed so EC2 nodes get DNS names

  tags = {
    Name = "${var.project_tag}-vpc"
  }
}

# IGW
# REMEMBER: diagram shows traffic flowing "through IGW" to reach ECR
# so the IGW is the single I/O point from the VPC to the internet
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_tag}-igw"
  }
}

# Public Subnets --> 1 per AZ
# REMEMBER: ALB is in this part because it needs to receive traffic directly from the internet
# the public subnet has a route to the IGW
resource "aws_subnet" "public" {
  count             = length(var.availability_zones)
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.public_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]

  #when an EC2 (or ALB) is launched, the it will give it a public IP automatically
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_tag}-public-subnet-${count.index + 1}"
    #tags are NECCESARY for the AWS Load Balancer Controller to
    #auto find the right subnets for the ALB
    "kubernetes.io/role/elb"                    = "1"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
  }
}

# Private Subnets --> 1 per AZ
# REMEMBER: EKS worker nodes and RDS are here, so private subnet = NO direct route to the IGW
resource "aws_subnet" "private" {
  count             = length(var.availability_zones)
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]

  map_public_ip_on_launch = false   # no auto public IPs

  tags = {
    Name = "${var.project_tag}-private-subnet-${count.index + 1}"
    #the tags tell the LB controller these subnets are for internal load balancers
    "kubernetes.io/role/internal-elb"           = "1"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
  }
}

# NAT Gateway --> 1 in each public subnet
# REMEMBER: It lets OUTBOUND traffic (i.e. pulling Docker images from ECR) leave the private subnet, 
# while blocking INBOUND traffic from the internet
# Notita: it lives in the PUBLIC subnet but routes traffic for the private subnet
resource "aws_eip" "nat" {
  count  = length(var.availability_zones)
  domain = "vpc"   #used for VPC-based EIPs (replaced the deprecated vpc = true)

  tags = {
    Name = "${var.project_tag}-nat-eip-${count.index + 1}"
  }
}

resource "aws_nat_gateway" "nat" {
  count         = length(var.availability_zones)
  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = aws_subnet.public[count.index].id   #NATG is in public subnet

  tags = {
    Name = "${var.project_tag}-nat-gw-${count.index + 1}"
  }

  depends_on = [aws_internet_gateway.igw]
}

# Route Table for Public Subnets
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "${var.project_tag}-public-rt"
  }
}

#association of the public route table with each public subnet
resource "aws_route_table_association" "public" {
  count          = length(var.availability_zones)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# Route Tables for Private Subnets --> 1 per AZ
# WHY one per AZ? Because each AZ has its own NATG
resource "aws_route_table" "private" {
  count  = length(var.availability_zones)
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat[count.index].id
  }

  tags = {
    Name = "${var.project_tag}-private-rt-${count.index + 1}"
  }
}

resource "aws_route_table_association" "private" {
  count          = length(var.availability_zones)
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private[count.index].id
}
