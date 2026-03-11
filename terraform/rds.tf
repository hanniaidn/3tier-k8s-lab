# DB subnet group
resource "aws_db_subnet_group" "main" {
  name        = "${var.project_tag}-db-subnet-group"
  description = "Subnet group for RDS Multi-AZ"
  subnet_ids  = aws_subnet.private[*].id   # both private subnets (AZ-A & AZ-B)

  tags = {
    Name = "${var.project_tag}-db-subnet-group"
  }
}

# RDS POSTGRESQL instance (multi-AZ)
resource "aws_db_instance" "main" {
  identifier     = "${var.project_tag}-postgres"
  engine         = "postgres"
  engine_version = "15"

  instance_class    = var.db_instance_class   #db.t3.micro for practice cost savings
  allocated_storage = 20                       #20G min for PostgreSQL

  db_name  = var.db_name       
  username = var.db_username  
  password = var.db_password   

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.rds.id]

  multi_az = true #AWS will automatically create a standby replica in the other AZ and keep it in sync

  publicly_accessible = false #db in private subnet, no internet access

  skip_final_snapshot = true #for practice, not for real applications

  storage_encrypted = true #storage encryption at rest

  tags = {
    Name = "${var.project_tag}-postgres"
  }
}
