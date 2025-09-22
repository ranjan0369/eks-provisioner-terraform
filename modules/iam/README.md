# IAM module

Purpose
-------

This module manages IAM resources required by the EKS control plane and worker nodes. It focuses on the minimum set of roles, policies, and instance profiles to allow the cluster and nodegroups to operate. Keep IAM logic isolated so policies can be audited and updated independently from compute or networking code.

What it creates
---------------

- IAM roles for EKS (control plane or node-role depending on root composition)
- IAM policies and inline policies required by worker nodes
- Instance profiles if the configuration provisions EC2-based worker nodes

Important variables
-------------------

- cluster_name — used to name roles and policies
- node_role_name — optional override for worker node role name
- extra_policies — list of additional policy ARNs to attach to node role

Outputs
-------

- node_role_arn — ARN for the node role
- node_instance_profile — instance profile name (if created)
- role_ids — map of created role IDs (control plane vs node roles)

Usage example
-------------

```hcl
module "iam" {
  source       = "./modules/iam"
  cluster_name = var.cluster_name
  extra_policies = ["arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess"]
}
```

Notes and security considerations
--------------------------------

- Keep policies as narrow as possible. Where you need broader permissions for convenience, consider scoping them to ARNs (for example limiting S3 access to a specific bucket).
- Review policies and rotate credentials regularly; prefer using IRSA (IAM Roles for Service Accounts) for fine-grained pod permissions when possible.
