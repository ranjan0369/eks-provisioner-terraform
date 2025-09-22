# VPC module

Purpose
-------

This module creates a dedicated VPC for the EKS cluster, a small set of public subnets, an internet gateway, and a public route table. It's intentionally minimal: the module provides a working network foundation suitable for a single-cluster setup and can be extended for private subnets, NAT gateways, or multiple AZs.

What it creates
---------------

- aws_vpc
- aws_subnet (count-based)
- aws_internet_gateway
- aws_route_table
- aws_route_table_association(s)

Important variables
-------------------

- cidr_block (default `10.0.0.0/16` in root usage) — the VPC CIDR.
- public_subnet_count (in repository usage this is implemented with `count = 2`) — number of public subnets to create. The module derives each subnet CIDR using `cidrsubnet()`.

How subnet CIDRs are derived
---------------------------

The module uses Terraform's `cidrsubnet()` function to split the VPC CIDR into smaller subnets. For example, with a `10.0.0.0/16` VPC and `newbits = 8` the function will produce /24 subnets (0..255). The resource uses `count.index` to assign sequential subnets (for example: `10.0.0.0/24`, `10.0.1.0/24`).

Outputs
-------

- vpc_id — the created VPC ID
- public_subnet_ids — list of created public subnet IDs
- public_route_table_id — ID of the public route table

Usage example
-------------

In your root configuration:

```hcl
module "vpc" {
  source = "./modules/vpc"
  # optionally override variables such as cidr_block
}
```

Notes and extensions
--------------------

- For production use, consider adding private subnets, NAT gateways, and more than two AZs for resilience.
- Tag subnets with purpose-specific tags (e.g., `kubernetes.io/role/internal-elb`) as required by Kubernetes and cloud controllers.
