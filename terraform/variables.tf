# Definition of variables 

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "172.16.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for the public subnets (one per AZ)" #these hold the ALB, 1 per AZ
  type        = list(string)
  default     = ["172.16.0.0/24", "172.16.1.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for the private subnets (one per AZ)" #these hold EKS nodes+RDS
  type        = list(string)
  default     = ["172.16.2.0/24", "172.16.3.0/24"]
}

variable "availability_zones" {
  description = "The two AZs"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
  default     = "three-tier-cluster"
}

variable "node_instance_type" {
  description = "EC2 instance type for EKS worker nodes"
  type        = string
  default     = "t3.micro"
}

variable "node_desired_count" {
  description = "Worker nodes running normally"
  type        = number
  default     = 2
}

variable "node_min_count" {
  description = "Minimum worker nodes"
  type        = number
  default     = 1
}

variable "node_max_count" {
  description = "Maximum worker nodes"
  type        = number
  default     = 4
}

variable "db_name" {
  description = "Name of the PostgreSQL database"
  type        = string
  default     = "threetierdb"
}

variable "db_username" {
  description = "Master username for RDS"
  type        = string
  default     = "dbadmin"
}

variable "db_password" {
  description = "Master password for RDS"
  type        = string
  default     = "3tierK8sLAB"
  sensitive   = true
}

variable "db_instance_class" {
  description = "RDS instance size"
  type        = string
  default     = "db.t3.micro"
}

variable "project_tag" {
  description = "Tag to identify all resources from this practice "
  type        = string
  default     = "k8s-three-tier"
}
