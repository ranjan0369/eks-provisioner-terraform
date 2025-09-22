
# eks-provisioner-terraform

This repository contains Terraform modules and root configuration to provision an AWS VPC and an Amazon EKS cluster along with the minimum IAM and security resources required to run Kubernetes workloads. The layout separates responsibilities into small, focused modules so you can reuse them in other projects or extend them independently.

Key points:

- Purpose: provide a repeatable, modular Terraform configuration to create a VPC, subnets, IAM roles/policies, and the EKS cluster resources needed to bootstrap a production-like cluster.
- Scope: this repository focuses on networking, IAM, security configuration and EKS provisioning.
- Structure: core modules live under `modules/` and are intentionally small and opinionated so you can plug the module code into other repositories.

This README gives a high-level overview and usage guidance. For detailed per-module documentation see the `modules/<module>/README.md` files.

## Repository layout

- `main.tf`, `post-eks-setup.tf`, etc. — root Terraform configuration that composes the modules.
- `modules/`
	- `eks/` — EKS cluster resources and nodegroup(s)
	- `iam/` — IAM roles, policies and instance profile resources used by EKS and worker nodes
	- `security/` — Security groups and related rules for cluster communication
	- `vpc/` — VPC, subnets, route tables and internet gateway
- `mongodb/` — Helm chart for MongoDB (kept for reference; not part of Terraform provisioning here)

## Prerequisites

- Terraform (v1.0+ recommended) installed locally.
- AWS account with credentials configured (e.g. via AWS CLI, environment variables, or shared credentials file).
- Permissions to create VPCs, Subnets, Internet Gateways, IAM roles/policies, EKS clusters and related resources.

## Quick Usage

1. Review variables in `main.tf` and module `variables.tf` files and set any required values.
2. Initialize Terraform:

```bash
terraform init
```

3. Preview changes:

```bash
terraform plan
```

4. Apply:

```bash
terraform apply
```

After `apply` completes, the EKS cluster will be provisioned along with networking and basic IAM/security resources. There may be additional post-setup tasks (e.g., installing Helm charts or configuring kubeconfig) documented in `post-eks-setup.tf` or the module READMEs.

## Module design principles

- Small, focused modules: each module represents a single concern (networking, IAM, security, cluster).
- Sensible defaults: modules should work out-of-the-box with minimal required inputs.
- Composability: root configuration composes module outputs (for example, VPC and subnets are passed to the EKS module).

## Features

- Modular structure: the repository is organized into focused modules (`vpc`, `iam`, `security`, `eks`) so each concern can be developed, tested, and reused independently.
- Ready-to-use ALB Ingress support: the EKS module and example post-setup steps assume support for an Application Load Balancer (ALB) ingress controller (via AWS Load Balancer Controller). This makes exposing HTTP/HTTPS services easy and integrates with AWS ALB features (SSL termination, path-based routing, and security groups).
- EBS CSI Driver for dynamic storage: the configuration assumes or documents installation of the AWS EBS CSI driver to enable dynamic PersistentVolumeClaim provisioning using EBS volumes. This allows pods to request storage dynamically and is the recommended approach for stateful workloads on EKS.

## Contributing and Notes

- When extending modules, prefer optional variables and avoid breaking changes.
- Keep IAM policies as minimal as practical; prefer managed policies where appropriate.
- Use `terraform plan` before `terraform apply` and follow your organization's change control process.

## Module READMEs

See the following module READMEs for details:

- `modules/vpc/README.md`
- `modules/iam/README.md`
- `modules/security/README.md`
- `modules/eks/README.md`

