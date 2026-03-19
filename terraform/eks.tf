# IAM role for EKS CONTROL PLANE
# the EKS service needs a role to call AWS APIs on my behalf
# (i.e. to manage ENIs for pod networking)
resource "aws_iam_role" "eks_cluster_role" {
  name = "${var.project_tag}-eks-cluster-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "eks.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

# attaching the AWS-managed policy that gives EKS the permissions it needs
resource "aws_iam_role_policy_attachment" "eks_cluster_policy" {
  role       = aws_iam_role.eks_cluster_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

# IAM role for EKS WORKER NODES
# worker nodes (EC2 instances) need permissions to: register with the EKS cluster, 
# pull container images from ECR, access AWS services (CloudWatch logs, etc)
resource "aws_iam_role" "eks_node_role" {
  name = "${var.project_tag}-eks-node-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }   # EC2 nodes use this role
      Action    = "sts:AssumeRole"
    }]
  })
}

# policies required for EKS worker nodes
resource "aws_iam_role_policy_attachment" "eks_worker_node_policy" {
  role       = aws_iam_role.eks_node_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}

resource "aws_iam_role_policy_attachment" "eks_cni_policy" {
  role       = aws_iam_role.eks_node_role.name
  # VPC CNI = Container Network Interface --> enables pod level networking in the VPC (aka gives each pod 
  # its own IP address from the subnet CIDR range
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}

resource "aws_iam_role_policy_attachment" "ecr_read_policy" {
  role       = aws_iam_role.eks_node_role.name
  #lets nodes pull images from ECR --> from the diagram the nodes are connecting to ECR
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}
# IAM Policy for AWS Load Balancer Controller
# Why? --> AWS Load Balancer Controller runs inside EKS pods and needs to
# call AWS APIs to create/manage ALBs, the node role it runs
# under needs explicit permission
data "http" "alb_controller_policy" { #AWS official policy 
  url = "https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/v2.7.1/docs/install/iam_policy.json"
}

resource "aws_iam_policy" "alb_controller" {
  name        = "${var.project_tag}-alb-controller-policy"
  description = "IAM policy for AWS Load Balancer Controller"
  policy      = data.http.alb_controller_policy.response_body
}

# ALB controller policy attached to the node role
# aka --> what actually grants the nodes permission to manage ALBs
resource "aws_iam_role_policy_attachment" "alb_controller_policy" {
  role       = aws_iam_role.eks_node_role.name
  policy_arn = aws_iam_policy.alb_controller.arn
}

# EKS CLUSTER
resource "aws_eks_cluster" "main" {
  name     = var.cluster_name
  role_arn = aws_iam_role.eks_cluster_role.arn
  version  = "1.29"   #k8s version (update to 1.30 soon)

  vpc_config {
    # cluster's network lives in the private subnets
    subnet_ids = aws_subnet.private[*].id

    # the cluster API endpoint should not be publicly accessible
    # (kubectl connects via the kubeconfig using AWS auth)
    endpoint_private_access = true
    endpoint_public_access  = true   # for the practice so kubectl works from laptop

    security_group_ids = [aws_security_group.eks_nodes.id]
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks_cluster_policy
  ]

  tags = {
    Name = var.cluster_name
  }
}

# EKS managed node group --> what creates the actual EC2 worker nodes
# Managed = AWS handles OS patching and node lifecycle
# The diagram shows:
# EC2 (Node) in AZ-A private subnet
# EC2 (Node) in AZ-B private subnet
# Each node runs pods 
# EKS cluster auto-creates an ASG to manage the nodes
resource "aws_eks_node_group" "main" {
  cluster_name    = aws_eks_cluster.main.name
  node_group_name = "${var.project_tag}-node-group"
  node_role_arn   = aws_iam_role.eks_node_role.arn

  # nodes go into private subnets
  subnet_ids = aws_subnet.private[*].id

  instance_types = [var.node_instance_type]   # t3.micro

  scaling_config {
    desired_size = var.node_desired_count   # 2 nodes (one per AZ)
    min_size     = var.node_min_count       # 1
    max_size     = var.node_max_count       # 4
  }

  # controls how many nodes can be unavailable during a rolling update
  update_config {
    max_unavailable = 1
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks_worker_node_policy,
    aws_iam_role_policy_attachment.eks_cni_policy,
    aws_iam_role_policy_attachment.ecr_read_policy,
  ]

  tags = {
    Name = "${var.project_tag}-node-group"
  }
}

# ECR repositories
resource "aws_ecr_repository" "frontend" {
  name                 = "frontend-repo"
  image_tag_mutability = "MUTABLE"   # allows overwriting the :latest tag

  image_scanning_configuration {
    scan_on_push = true   # look for known CVEs when an image is pushed 
  }

  tags = {
    Name = "frontend-repo"
  }
}

resource "aws_ecr_repository" "backend" {
  name                 = "backend-repo"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = {
    Name = "backend-repo"
  }
}
