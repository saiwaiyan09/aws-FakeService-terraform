variable "region" {
  type        = string
  description = "AWS Region to deploy to"
  default     = "ap-southeast-1"
}

variable "key_pair" {
  type        = string
  description = "Name of the EC2 Key Pair to use"
  default     = "cap-keypair-2"
}

variable "profile" {
  type        = string
  description = "AWS Profile to use"
  default     = "master-console-admin"
}
