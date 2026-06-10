locals {
  customer_vpc_cidr  = "10.0.0.0/16"
  account_vpc_cidr   = "172.31.0.0/16"
  statement_vpc_cidr = "192.168.0.0/16"
}

# ------------------------------------------------------------------------------
# VPCs using the custom module
# ------------------------------------------------------------------------------

module "customer_vpc" {
  source = "./modules/vpc_subnet"

  vpc_name            = "customer-profile-vpc"
  vpc_cidr            = local.customer_vpc_cidr
  public_subnet_cidr  = "10.0.0.0/24"
  private_subnet_cidr = "10.0.1.0/24"
  create_igw          = true
  create_nat_gateway  = false
}

module "account_vpc" {
  source = "./modules/vpc_subnet"

  vpc_name            = "account-vpc"
  vpc_cidr            = local.account_vpc_cidr
  public_subnet_cidr  = "172.31.1.0/24"
  private_subnet_cidr = "172.31.0.0/24"
  create_igw          = true
  create_nat_gateway  = true
}

module "statement_vpc" {
  source = "./modules/vpc_subnet"

  vpc_name            = "statement-vpc"
  vpc_cidr            = local.statement_vpc_cidr
  public_subnet_cidr  = "192.168.1.0/24"
  private_subnet_cidr = "192.168.0.0/24"
  create_igw          = true
  create_nat_gateway  = true
}

# ------------------------------------------------------------------------------
# VPC Peering
# ------------------------------------------------------------------------------

# Peering: Customer <-> Account
resource "aws_vpc_peering_connection" "customer_account" {
  vpc_id      = module.customer_vpc.vpc_id
  peer_vpc_id = module.account_vpc.vpc_id
  auto_accept = true

  tags = {
    Name = "customer-to-account-peering"
  }
}

# Routes for Customer <-> Account peering
resource "aws_route" "customer_to_account_public" {
  route_table_id            = module.customer_vpc.public_route_table_id
  destination_cidr_block    = local.account_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.customer_account.id
}

resource "aws_route" "customer_to_account_private" {
  route_table_id            = module.customer_vpc.private_route_table_id
  destination_cidr_block    = local.account_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.customer_account.id
}

resource "aws_route" "account_to_customer_public" {
  route_table_id            = module.account_vpc.public_route_table_id
  destination_cidr_block    = local.customer_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.customer_account.id
}

resource "aws_route" "account_to_customer_private" {
  route_table_id            = module.account_vpc.private_route_table_id
  destination_cidr_block    = local.customer_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.customer_account.id
}

# Peering: Account <-> Statement
resource "aws_vpc_peering_connection" "account_statement" {
  vpc_id      = module.account_vpc.vpc_id
  peer_vpc_id = module.statement_vpc.vpc_id
  auto_accept = true

  tags = {
    Name = "account-to-statement-peering"
  }
}

# Routes for Account <-> Statement peering
resource "aws_route" "account_to_statement_public" {
  route_table_id            = module.account_vpc.public_route_table_id
  destination_cidr_block    = local.statement_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.account_statement.id
}

resource "aws_route" "account_to_statement_private" {
  route_table_id            = module.account_vpc.private_route_table_id
  destination_cidr_block    = local.statement_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.account_statement.id
}

resource "aws_route" "statement_to_account_public" {
  route_table_id            = module.statement_vpc.public_route_table_id
  destination_cidr_block    = local.account_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.account_statement.id
}

resource "aws_route" "statement_to_account_private" {
  route_table_id            = module.statement_vpc.private_route_table_id
  destination_cidr_block    = local.account_vpc_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.account_statement.id
}

# ------------------------------------------------------------------------------
# Security Groups
# ------------------------------------------------------------------------------

resource "aws_security_group" "customer" {
  name        = "customer-sg"
  description = "Allow inbound SSH and HTTP from anywhere"
  vpc_id      = module.customer_vpc.vpc_id

  ingress {
    description = "SSH from anywhere"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTP from anywhere"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "customer-sg"
  }
}

resource "aws_security_group" "account" {
  name        = "account-sg"
  description = "Allow inbound SSH and HTTP only from Customer VPC"
  vpc_id      = module.account_vpc.vpc_id

  ingress {
    description = "SSH from Customer VPC"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [local.customer_vpc_cidr]
  }

  ingress {
    description = "HTTP from Customer VPC"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [local.customer_vpc_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "account-sg"
  }
}

resource "aws_security_group" "statement" {
  name        = "statement-sg"
  description = "Allow inbound SSH and HTTP only from Account VPC"
  vpc_id      = module.statement_vpc.vpc_id

  ingress {
    description = "SSH from Account VPC"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [local.account_vpc_cidr]
  }

  ingress {
    description = "HTTP from Account VPC"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [local.account_vpc_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "statement-sg"
  }
}

# ------------------------------------------------------------------------------
# AMI Data Source
# ------------------------------------------------------------------------------

data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

# ------------------------------------------------------------------------------
# EC2 Instances
# ------------------------------------------------------------------------------

resource "aws_instance" "statement" {
  ami           = data.aws_ami.al2023.id
  instance_type = "t3.micro"
  key_name      = var.key_pair
  subnet_id     = module.statement_vpc.private_subnet_id

  vpc_security_group_ids = [aws_security_group.statement.id]

  user_data = <<-EOF
    #!/bin/bash
    dnf update -y
    dnf install -y unzip lsof

    curl -sL https://github.com/nicholasjackson/fake-service/releases/download/v0.26.0/fake-service-linux-amd64.zip -o fake-service.zip
    unzip fake-service.zip -d /usr/local/bin/
    chmod +x /usr/local/bin/fake-service

    cat <<'SERVICE' > /etc/systemd/system/statement-api.service
    [Unit]
    Description=Fake Service Statement API
    After=network.target

    [Service]
    Type=simple
    Environment="LISTEN_ADDR=0.0.0.0:80"
    Environment="NAME=statement-api"
    ExecStart=/usr/local/bin/fake-service
    Restart=always

    [Install]
    WantedBy=multi-user.target
    SERVICE

    systemctl daemon-reload
    systemctl enable statement-api
    systemctl start statement-api
  EOF

  tags = {
    Name = "statement-ec2"
  }
}

resource "aws_instance" "account" {
  ami           = data.aws_ami.al2023.id
  instance_type = "t3.micro"
  key_name      = var.key_pair
  subnet_id     = module.account_vpc.private_subnet_id

  vpc_security_group_ids = [aws_security_group.account.id]

  user_data = <<-EOF
    #!/bin/bash
    dnf update -y
    dnf install -y unzip lsof

    curl -sL https://github.com/nicholasjackson/fake-service/releases/download/v0.26.0/fake-service-linux-amd64.zip -o fake-service.zip
    unzip fake-service.zip -d /usr/local/bin/
    chmod +x /usr/local/bin/fake-service

    cat <<'SERVICE' > /etc/systemd/system/account-api.service
    [Unit]
    Description=Fake Service Account API
    After=network.target

    [Service]
    Type=simple
    Environment="LISTEN_ADDR=0.0.0.0:80"
    Environment="NAME=account-api"
    Environment="UPSTREAM_URIS=http://${aws_instance.statement.private_ip}:80"
    ExecStart=/usr/local/bin/fake-service
    Restart=always

    [Install]
    WantedBy=multi-user.target
    SERVICE

    systemctl daemon-reload
    systemctl enable account-api
    systemctl start account-api
  EOF

  tags = {
    Name = "account-ec2"
  }
}

resource "aws_instance" "customer" {
  ami                         = data.aws_ami.al2023.id
  instance_type               = "t3.micro"
  key_name                    = var.key_pair
  subnet_id                   = module.customer_vpc.public_subnet_id
  associate_public_ip_address = true

  vpc_security_group_ids = [aws_security_group.customer.id]

  user_data = <<-EOF
    #!/bin/bash
    dnf update -y
    dnf install -y unzip lsof

    curl -sL https://github.com/nicholasjackson/fake-service/releases/download/v0.26.0/fake-service-linux-amd64.zip -o fake-service.zip
    unzip fake-service.zip -d /usr/local/bin/
    chmod +x /usr/local/bin/fake-service

    cat <<'SERVICE' > /etc/systemd/system/customer-api.service
    [Unit]
    Description=Fake Service Customer API
    After=network.target

    [Service]
    Type=simple
    Environment="LISTEN_ADDR=0.0.0.0:80"
    Environment="NAME=customer-api"
    Environment="UPSTREAM_URIS=http://${aws_instance.account.private_ip}:80"
    ExecStart=/usr/local/bin/fake-service
    Restart=always

    [Install]
    WantedBy=multi-user.target
    SERVICE

    systemctl daemon-reload
    systemctl enable customer-api
    systemctl start customer-api
  EOF

  tags = {
    Name = "customer-ec2"
  }
}
