variable "vpc_name" {
  type        = string
  description = "Name of the VPC"
}

variable "vpc_cidr" {
  type        = string
  description = "CIDR block for the VPC"
}

variable "public_subnet_cidr" {
  type        = string
  description = "CIDR block for the public subnet"
}

variable "private_subnet_cidr" {
  type        = string
  description = "CIDR block for the private subnet"
}

variable "create_igw" {
  type        = bool
  description = "Whether to create an Internet Gateway"
  default     = false
}

variable "create_nat_gateway" {
  type        = bool
  description = "Whether to create a NAT Gateway in the public subnet"
  default     = false
}
