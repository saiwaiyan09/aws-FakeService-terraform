# 🚀 Multi-VPC Microservice Chaining Architecture with Terraform

This repository contains a production-ready, highly modularized Terraform blueprint to deploy a multi-VPC banking microservice ecosystem in AWS (ap-southeast-1). It demonstrates advanced AWS networking patterns, secure cross-VPC communication, and automated infrastructure provisioning.

## 🏗️ Architecture Overview

The project simulates a secure banking backend divided into three logically isolated subsystems across different VPCs:

Customer Profile VPC (10.0.0.0/16)
Hosts the public-facing customer-service inside a Public Subnet, exposing API endpoints to the external world via an Internet Gateway.

Account VPC (172.31.0.0/16)
Hosts the internal account-service inside a Private Subnet, acting as a middle-tier service.

Statement VPC (192.168.0.0/16)
Hosts the core data-tier statement-service inside a Private Subnet.

### 🔗 Service Dependency & Traffic Flow

When a user queries the frontend client, the traffic chains sequentially as follows:

User / Client
      │
      ▼
Customer Service (Public)
      │
      │ VPC Peering
      ▼
Account Service (Private)
      │
      │ VPC Peering
      ▼
Statement Service (Private)


Important: VPC peering is non-transitive. The Customer Service cannot communicate directly with the Statement Service through the Account VPC.

## 🛠️ Key Technical Features Demonstrated

Infrastructure as Code (IaC): Designed and packaged reusable local Terraform modules (modules/vpc_subnet) using advanced Terraform components such as dynamic blocks and ternary conditional count arguments.
Intra-Region VPC Peering: Established secure peering connections between isolated VPCs with customized bidirectional routing policies across asymmetric public/private subnet route tables.
Secured NAT Routing: Configured dedicated AWS NAT Gateways to allow instances in private subnets to securely access external resources such as GitHub and package repositories without exposing the instances to unsolicited inbound internet traffic.
Least-Privilege Security Groups: Implemented restrictive firewall rules allowing application traffic on port 80 and administrative management traffic on port 22 only from explicitly permitted upstream VPC CIDR ranges.
Immutable Bootstrapping: Embedded native Linux Bash initialization scripts within the instance lifecycle to update repositories, resolve build dependencies, compile external upstream services, configure systemd services, and inject environment-specific configuration.
Multi-Tier Network Isolation: Each microservice is deployed into a dedicated VPC and subnet tier, limiting communication to explicitly defined network paths.

## 📂 Repository Structure

.
├── providers.tf
├── main.tf
├── variables.tf
├── outputs.tf
└── modules/
    └── vpc_subnet/
        ├── main.tf
        ├── variables.tf
        └── outputs.tf


## 🌐 Network Architecture

The environment consists of three independent VPCs:

Service	VPC CIDR	Subnet Type	Internet Access	Upstream Dependency
Customer Service	10.0.0.0/16	Public	Internet Gateway	External Client
Account Service	172.31.0.0/16	Private	NAT Gateway	Customer Service
Statement Service	192.168.0.0/16	Private	NAT Gateway	Account Service

### 🔐 VPC Peering Model

┌──────────────────────────┐
│     Customer VPC         │
│      10.0.0.0/16         │
│                          │
│  Customer Service        │
│       Public             │
└────────────┬─────────────┘
             │
             │ VPC Peering
             ▼
┌──────────────────────────┐
│       Account VPC        │
│      172.31.0.0/16       │
│                          │
│   Account Service        │
│       Private            │
└────────────┬─────────────┘
             │
             │ VPC Peering
             ▼
┌──────────────────────────┐
│     Statement VPC        │
│     192.168.0.0/16       │
│                          │
│  Statement Service       │
│       Private            │
└──────────────────────────┘


The routing model intentionally does not create a direct Customer VPC → Statement VPC route.

Because AWS VPC peering is non-transitive, traffic must follow the intended service-to-service dependency chain.

## 🔒 Security Model

The security groups implement service-level network restrictions.

### Customer Service

The Customer Service is publicly reachable because it represents the external application entry point.

HTTP  : TCP/80
Source: 0.0.0.0/0


Administrative SSH access should be restricted to a trusted management CIDR rather than exposing port 22 globally.

### Account Service

The Account Service is private and should accept application traffic only from the Customer VPC:

HTTP  : TCP/80
Source: 10.0.0.0/16


It does not require direct inbound internet access.

### Statement Service

The Statement Service is the deepest application tier and should accept traffic only from the Account VPC:

HTTP  : TCP/80
Source: 172.31.0.0/16


The Customer VPC therefore does not have an authorized application path directly into the Statement Service.

## 🚪 NAT Gateway Routing

Private services require outbound internet access for operations such as package installation and application bootstrapping.

Private EC2 Instance
        │
        ▼
Private Route Table
        │
        ▼
NAT Gateway
        │
        ▼
Internet Gateway
        │
        ▼
Internet


NAT Gateway access is outbound-only from the perspective of the private instances. It does not expose those instances as publicly reachable internet endpoints.

## 🚦 Verified Production Test Response

The successful sequential cross-VPC microservice handshakes were verified through standard endpoint queries on the network boundary.

The following JSON instrumentation confirms the expected end-to-end traversal across the independent VPCs with HTTP 200 OK responses.

{
  "name": "customer-service",
  "uri": "/",
  "type": "HTTP",
  "ip_addresses": [
    "10.0.0.14"
  ],
  "duration": "60.026411ms",
  "body": "customer-service",
  "upstream_calls": {
    "http://172.31.0.132:80": {
      "name": "account-service",
      "uri": "http://172.31.0.132:80",
      "type": "HTTP",
      "ip_addresses": [
        "172.31.0.132"
      ],
      "duration": "56.650737ms",
      "body": "account-service",
      "upstream_calls": {
        "http://192.168.0.139:80": {
          "name": "statement-service",
          "uri": "http://192.168.0.139:80",
          "type": "HTTP",
          "ip_addresses": [
            "192.168.0.139"
          ],
          "duration": "56.534µs",
          "body": "statement-service",
          "code": 200
        }
      },
      "code": 200
    }
  },
  "code": 200
}


### ✅ Verification Summary

The test confirms the following sequence:

Customer Service
10.0.0.14
     │
     │ HTTP 200
     ▼
Account Service
172.31.0.132
     │
     │ HTTP 200
     ▼
Statement Service
192.168.0.139
     │
     ▼
HTTP 200


This validates the intended application dependency chain:

Customer → Account → Statement


## 🚀 Deployment Instructions

### Prerequisites

Before deploying the infrastructure, ensure the following tools are installed and configured:

AWS CLI
Terraform CLI v1.5+
An AWS account with sufficient IAM permissions
Valid AWS credentials configured for the target account

Verify your AWS credentials:

aws sts get-caller-identity


Verify your Terraform installation:

terraform version


### 1. Clone the Repository

git clone <repository-url>
cd <repository-directory>


### 2. Initialize Terraform

terraform init


### 3. Validate the Configuration

terraform validate


### 4. Review the Execution Plan

terraform plan


Review the planned resources carefully before applying the configuration.

### 5. Deploy the Infrastructure

terraform apply -auto-approve


Terraform will provision the VPCs, subnets, gateways, route tables, VPC peering connections, security groups, and compute resources defined by the configuration.

### 6. Review Terraform Outputs

terraform output


## 🧪 Testing the Microservice Chain

After deployment, query the Customer Service endpoint:

curl http://<customer-service-public-ip>/


The expected response should demonstrate the complete service chain:

Customer Service
    ↓
Account Service
    ↓
Statement Service


A successful request should ultimately return an HTTP 200 response from the complete dependency chain.

## 🧭 Troubleshooting

If the service chain does not work, verify the following components.

### VPC Peering

Confirm that the peering connections are active:

aws ec2 describe-vpc-peering-connections


### Route Tables

Expected logical routes include:

Customer VPC
10.0.0.0/16
    └── 172.31.0.0/16 → Customer/Account Peering

Account VPC
172.31.0.0/16
    ├── 10.0.0.0/16 → Customer/Account Peering
    └── 192.168.0.0/16 → Account/Statement Peering

Statement VPC
192.168.0.0/16
    └── 172.31.0.0/16 → Account/Statement Peering


There should not be a direct:

10.0.0.0/16 → 192.168.0.0/16


route through VPC peering.

### Security Groups

Verify that:

Customer Service permits the required public HTTP traffic.
Account Service permits HTTP from 10.0.0.0/16.
Statement Service permits HTTP from 172.31.0.0/16.
Administrative access is restricted to an appropriate management CIDR.

### Instance Services

Check that the application service is listening on port 80:

sudo ss -lntp


You can also verify the local service directly:

curl http://localhost/


## 💡 Key Takeaways & Skills Applied

This project demonstrates practical experience with:

Multi-VPC AWS network architecture
VPC peering and non-transitive routing
Public and private subnet design
Route-table configuration
NAT Gateway architecture
Security group least-privilege principles
Terraform module development
Terraform variable passing
Dynamic Terraform resource configuration
Conditional resource creation
EC2 user-data bootstrapping
Cross-VPC microservice communication
Infrastructure troubleshooting
End-to-end service dependency validation

## 🔐 Production Hardening Recommendations

Although this project demonstrates a production-style architecture, additional controls should be considered before using the blueprint for a real banking production workload.

Recommended improvements include:

Use HTTPS/TLS rather than plain HTTP between services.
Use private DNS/service discovery rather than hard-coded private IP addresses.
Replace SSH-based administration with AWS Systems Manager Session Manager.
Store secrets in AWS Secrets Manager or Systems Manager Parameter Store.
Use immutable AMIs or container images instead of compiling applications during instance startup.
Restrict outbound security-group rules where practical.
Enable VPC Flow Logs.
Implement centralized CloudWatch logging and monitoring.
Use a remote Terraform state backend with state locking.
Pin Terraform provider versions.
Add automated Terraform security scanning to CI/CD.
Separate development, staging, and production environments.
Consider AWS Transit Gateway when the number of VPCs becomes large enough that individual peering connections become difficult to manage.

## 🧹 Cleanup

When you are finished exploring the infrastructure, destroy all Terraform-managed resources:

terraform destroy -auto-approve


## 📜 License

This project is provided for educational and demonstration purposes. Add your preferred license information here if the repository is intended for public distribution.