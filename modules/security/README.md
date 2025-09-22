# Security module

Purpose
-------

This module encapsulates security groups and ingress/egress rules required by the EKS cluster and worker nodes. Keeping security rules in a dedicated module helps to centralize and audit network access control for cluster components.

What it creates
---------------

- Security groups for control plane communication and worker nodes
- Rules that allow cluster internal communication (node <-> node, control plane <-> node)
- Optional rules to allow external access (SSH, HTTP/HTTPS) depending on variables

Important variables
-------------------

- allow_ssh — boolean to allow SSH from a specified CIDR
- allowed_admin_cidr — CIDR block for administrative access
- enable_public_ingress — flag to allow load balancer traffic from 0.0.0.0/0 for public services

Outputs
-------

- cluster_security_group_id — security group for cluster control plane components
- node_security_group_id — security group for worker nodes

Usage example
-------------

```hcl
module "security" {
  source            = "./modules/security"
  allow_ssh         = false
  allowed_admin_cidr = "203.0.113.0/24"
}
```

Notes and best practices
------------------------

- Limit SSH access to a small set of admin IPs. Avoid opening SSH to the world.
- Prefer using Kubernetes RBAC and network policies to restrict in-cluster access rather than relying solely on security groups.
- Consider integration with AWS Network Firewall or equivalent for advanced threat protection in production.
