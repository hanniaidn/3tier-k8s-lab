# SG1: internet-facing ALB
# REMEMBER: ALB is the entry point from the internet into the cluster; 
# it needs to accept HTTP/HTTPS from anywhere (end users)
resource "aws_security_group" "alb" {
  name        = "${var.project_tag}-alb-sg"
  description = "Allow HTTP and HTTPS traffic from the internet to the ALB"
  vpc_id      = aws_vpc.main.id

  #allow HTTP from anywhere
  ingress {
    description = "HTTP from internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  #allow HTTPS from anywhere
  ingress {
    description = "HTTPS from internet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # allow all outbound traffic --> ALB needs to forward requests to pods (on various high ports)
  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_tag}-alb-sg"
  }
}

# SG 2: EKS Worker Nodes
# REMEMBER: EKS worker nodes sit in private subnets. They should only
# receive traffic forwarded from the ALB. Direct internet access is a NO
# Notita: EKS also creates its own cluster SG automatically (as noted in diagram).
# the extra SG gives  more control in node level traffic
resource "aws_security_group" "eks_nodes" {
  name        = "${var.project_tag}-eks-nodes-sg"
  description = "Security group for EKS worker nodes in private subnets"
  vpc_id      = aws_vpc.main.id

  # allow traffic from ALB SG
  # (ALB forwards HTTP to pods on NodePort or dynamic ports)
  ingress {
    description     = "Traffic from ALB"
    from_port       = 0
    to_port         = 0
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  # allow nodes to talk to each other (pod-2-pod communication)
  # needed for ClusterIP services and kube-proxy routing
  ingress {
    description = "Node-2-node communication"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }

  # allow all (nodes need to pull images from ECR, call AWS APIs, etc)
  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_tag}-eks-nodes-sg"
    # EKS uses this tag to discover node SG
    "kubernetes.io/cluster/${var.cluster_name}" = "owned"
  }
}

# SG 3: RDS Database
# REMEMBER: The database tier should ONLY be reachable from the backend pods
# running on EKS nodes, no public internet access 
resource "aws_security_group" "rds" {
  name        = "${var.project_tag}-rds-sg"
  description = "Allow PostgreSQL only from EKS nodes"
  vpc_id      = aws_vpc.main.id

  # PostgreSQL port from EKS nodes only
  ingress {
    description     = "PostgreSQL from EKS nodes"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.eks_nodes.id]
  }

  # allow all (RDS needs to sync with the standby replica)
  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_tag}-rds-sg"
  }
}
