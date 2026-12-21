resource "aws_vpc" "redshift" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "cdebite-vpc"
  }
}

resource "aws_subnet" "redshift" {
  vpc_id            = aws_vpc.redshift.id
  availability_zone = "eu-central-1a"
  cidr_block        = "10.0.1.0/24"

  tags = {
    Name = "cdebite-subnet-1"
  }
}

resource "aws_internet_gateway" "redshift" {
  vpc_id = aws_vpc.redshift.id

  tags = {
    Name = "cdebite-igw"
  }
}

resource "aws_route_table" "redshift" {
  vpc_id = aws_vpc.redshift.id

  tags = {
    Name = "cdebite-public-rt"
  }
}

resource "aws_route" "internet" {
  route_table_id         = aws_route_table.redshift.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.redshift.id
}

resource "aws_route_table_association" "redshift" {
  subnet_id      = aws_subnet.redshift.id
  route_table_id = aws_route_table.redshift.id
}

resource "aws_redshift_subnet_group" "cdebite" {
  name       = "cdebite-redshift-subnets"
  subnet_ids = [aws_subnet.redshift.id]
}

resource "aws_security_group" "redshift" {
  name        = "cdebite-redshift-sg"
  description = "Allow Redshift access from the project owner IP"
  vpc_id      = aws_vpc.redshift.id

  tags = {
    Name = "cdebite-redshift-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "redshift_from_my_ip" {
  security_group_id = aws_security_group.redshift.id
  cidr_ipv4         = "188.89.122.68/32"
  from_port         = 5439
  to_port           = 5439
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "redshift_all_outbound" {
  security_group_id = aws_security_group.redshift.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_redshift_cluster" "cdebite" {
  cluster_identifier = "cdebite-warehouse"
  database_name      = "cdebite"
  master_username    = "cdebite_admin"

  # AWS creates the password and keeps it in Secrets Manager
  manage_master_password = true

  node_type    = "rg.large"
  cluster_type = "single-node"

  iam_roles                 = [aws_iam_role.redshift_s3_role.arn]
  vpc_security_group_ids    = [aws_security_group.redshift.id]
  cluster_subnet_group_name = aws_redshift_subnet_group.cdebite.name

  publicly_accessible = true
  encrypted           = true
  skip_final_snapshot = true

  depends_on = [
    aws_iam_role_policy_attachment.redshift_s3_read_access,
    aws_route.internet,
    aws_route_table_association.redshift,
  ]
}

output "redshift_endpoint" {
  value = aws_redshift_cluster.cdebite.endpoint
}

output "redshift_s3_role_arn" {
  value = aws_iam_role.redshift_s3_role.arn
}

output "redshift_password_secret_arn" {
  value = aws_redshift_cluster.cdebite.master_password_secret_arn
}