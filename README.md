# 🚀 Multi-VPC Microservice Chaining Architecture with Terraform

This repository contains a production-ready, highly modularized Terraform blueprint to deploy a multi-VPC banking microservice ecosystem in AWS (`ap-southeast-1`). It demonstrates advanced AWS networking patterns, secure cross-VPC communication, and automated infrastructure provisioning.

## 🏗️ Architecture Overview

The project simulates a secure banking backend divided into three logically isolated subsystems across different VPCs:

1. **Customer Profile VPC (`10.0.0.0/16`):** Hosts the public-facing `customer-service` inside a Public Subnet, exposing API endpoints to the external world via an Internet Gateway.
2. **Account VPC (`172.31.0.0/16`):** Hosts the internal `account-service` inside a Private Subnet, acting as a middle-tier service.
3. **Statement VPC (`192.168.0.0/16`):** Hosts the core data-tier `statement-service` inside a Private Subnet.

### 🔗 Service Dependency & Traffic Flow
When a user queries the frontend client, the traffic chains sequentially as follows:

`User / Client` ➔ `Customer Service (Public)` ➔ `Account Service (Private)` ➔ `Statement Service (Private)`

*Note: Transitive peering is forbidden to guarantee deep defense-in-depth isolation; the Customer Service cannot talk directly to the Statement Service.*

---

## 🛠️ Key Technical Features Demonstrated

* **Infrastructure as Code (IaC):** Designed and packaged reusable local Terraform modules (`modules/vpc_subnet`) using advanced components like `dynamic blocks` and ternary conditional `count` arguments.
* **Intra-Region VPC Peering:** Established secure peering connections between isolated VPCs with customized bidirectional routing policies across asymmetric public/private subnet route tables.
* **Secured NAT Routing:** Configured Dedicated AWS NAT Gateways to securely allow instances in the private subnet to fetch outbound application artifacts (from GitHub/Package Managers) without exposing them to inbound internet threats.
* **Zero-Trust Security Groups:** Implemented least-privilege firewall constraints restricting inward service API traffic (`Port 80`) and administrative management (`Port 22`) explicitly to the upstream VPC CIDR ranges.
* **Immutable Bootstrapping (User Data):** Embedded native Linux Bash initialization scripts within the runtime infrastructure lifecycle to auto-update repositories, resolve build dependencies, compile external upstream systemd-wrapped services (`fake-service`), and seamlessly inject environment configuration properties.

---

## 📂 Repository Structure

```text
.
├── providers.tf         # Multi-region configured engine setup
├── main.tf              # Root orchestrator executing local modules & peering blocks
├── variables.tf         # Global environment variables
├── outputs.tf           # Real-time asset inventory outputs (IP tracking)
└── modules/
    └── vpc_subnet/      # Enterprise-grade component factory module
        ├── main.tf      # Dynamic networks logic (VPC, Subnets, Gateways)
        ├── variables.tf # Input validation declarations
        └── outputs.tf   # Module exporting resource descriptors

---

## 🚦 Verified Production Test Response

The successful sequential cross-VPC microservice handshakes were verified through standard endpoint queries on the network boundary. Below is the verified JSON instrumentation logging confirming low-latency, end-to-end traversal mapping across independent VPC endpoints via `HTTP 200 OK`:

```json
{
  "name": "customer-service",
  "uri": "/",
  "type": "HTTP",
  "ip_addresses": ["10.0.0.14"],
  "duration": "60.026411ms",
  "body": "customer-service",
  "upstream_calls": {
    "[http://172.31.0.132:80](http://172.31.0.132:80)": {
      "name": "account-service",
      "uri": "[http://172.31.0.132:80](http://172.31.0.132:80)",
      "type": "HTTP",
      "ip_addresses": ["172.31.0.132"],
      "duration": "56.650737ms",
      "body": "account-service",
      "upstream_calls": {
        "[http://192.168.0.139:80](http://192.168.0.139:80)": {
          "name": "statement-service",
          "uri": "[http://192.168.0.139:80](http://192.168.0.139:80)",
          "type": "HTTP",
          "ip_addresses": ["192.168.0.139"],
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
```

## 🚀 Deployment Instructions

### Prerequisites
* AWS CLI configured with proper IAM administrative permissions.
* Terraform CLI (`v1.5+` recommended) installed.

### Execution
1. Clone this repository to your local machine.
2. Initialize the backend providers and download local core module registries:
   ```bash
   terraform init
   ```
3. Evaluate the structural components blueprint and dry-run execution manifests:
   ```bash
   terraform plan
   ```
4. Build out the modular AWS Cloud network components automatically:
   ```bash
   terraform apply -auto-approve
   ```

### 💡 Key Takeaways & Skills Applied
* Multi-VPC network design patterns and isolation strategies.
* Mastery over complex Terraform variable passing, dependency injection, and child module patterns.
* Deep understanding of route priorities, gateway attachments, and enterprise network troubleshooting.

## 🧹 Cleanup
When you are finished exploring the infrastructure, run the following command to tear down all resources:
```bash
terraform destroy -auto-approve
```


