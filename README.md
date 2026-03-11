# 3-Tier Architecture: EKS + Kubernetes Practice
***Based on the diagram by:** Emmanuel Romero  

## Architecture Overview

This practice deploys a 3-tier application on AWS using:
- Web Tier (Frontend): Next.js app running in Kubernetes pods (EKS)
- App Tier (Backend): NestJS app running in Kubernetes pods (EKS)
- Data Tier (Database): Amazon RDS (PostgreSQL) with Primary + Standby

The infrastructure lives inside a VPC spread across 2 AZs for high availability.


## Project Structure

```
3tier-k8s-lab/
├── terraform/
│   ├── main.tf          # Providers
│   ├── variables.tf     # Input variables
│   ├── outputs.tf       # Outputs (VPC ID, EKS endpoint, more...)
│   ├── vpc.tf           # VPC, subnets, IGW, route tables
│   ├── security_groups.tf  # Security groups
│   ├── eks.tf           # EKS cluster + node group
│   └── rds.tf           # RDS Primary + Standby (Multi-AZ)
├── k8s/
│   ├── frontend/
│   │   ├── deployment.yaml   # Deployment + HPA for frontend pods
│   │   └── service.yaml      # ClusterIP service for frontend
│   ├── backend/
│   │   ├── deployment.yaml   # Deployment + HPA for backend pods
│   │   └── service.yaml      # ClusterIP service for backend
│   └── database/
│       └── secret.yaml       # K8s Secret for DB credentials
└── README.md
```


