# Outputs on terminal

output "vpc_id" {
  description = "ID of the VPC created"
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = aws_subnet.private[*].id
}

output "eks_cluster_name" {
  description = "EKS cluster name" #used in the aws eks update-kubeconfig command
  value       = aws_eks_cluster.main.name
}

output "eks_cluster_endpoint" {
  description = "HTTPS endpoint for the Kubernetes API (master node)" #control plane
  value       = aws_eks_cluster.main.endpoint
}

output "eks_cluster_version" {
  description = "Kubernetes version running"
  value       = aws_eks_cluster.main.version
}

output "ecr_frontend_url" {
  description = "ECR URL for frontend image" #used this in docker push and k8s deployment
  value       = aws_ecr_repository.frontend.repository_url
}

output "ecr_backend_url" {
  description = "ECR URL for backend image" #used this in docker push and k8s deployment
  value       = aws_ecr_repository.backend.repository_url
}

output "rds_endpoint" {
  description = "The RDS connection endpoint (hostname)" #used as DB_HOST in the backend
  value       = aws_db_instance.main.endpoint
  # Note: this is the SINGLE endpoint — AWS auto-routes to primary or standby
}

output "rds_db_name" {
  description = "The database name to connect to"
  value       = aws_db_instance.main.db_name
}

output "kubeconfig_command" {
  description = "Run this command to configure kubectl after terraform apply"
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${aws_eks_cluster.main.name}"
}
