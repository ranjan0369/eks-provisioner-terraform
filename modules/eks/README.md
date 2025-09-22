# EKS module

Purpose
-------

This module provisions an Amazon EKS cluster and one or more nodegroups. It assumes networking (VPC and subnets), IAM roles, and security groups are provided or created elsewhere and accepts those as inputs. The module focuses on cluster creation and simple nodegroup management to keep the module small and composable.

What it creates
---------------

- aws_eks_cluster
- aws_eks_node_group or aws_autoscaling_group/launch_template depending on implementation
- kubeconfig output (or instructions to generate kubeconfig)

Important variables
-------------------

- cluster_name — name of the EKS cluster
- vpc_id — VPC ID where the cluster will be created
- subnet_ids — list of subnet IDs to use for the cluster (public/private depending on architecture)
- node_instance_type — instance type for worker nodes
- node_desired_capacity, node_min_size, node_max_size — sizing for nodegroups

Outputs
-------

- cluster_endpoint — API server endpoint
- cluster_certificate_authority_data — CA data for kubeconfig
- node_role_arn — ARN of the IAM role attached to nodes
- kubeconfig — (if provided) or instructions to build kubeconfig using `aws eks update-kubeconfig`

Usage example
-------------

```hcl
module "eks" {
  source         = "./modules/eks"
  cluster_name   = var.cluster_name
  vpc_id         = module.vpc.vpc_id
  subnet_ids     = module.vpc.public_subnet_ids
  node_instance_type = "t3.medium"
}
```

Notes
-----

- Prefer using private subnets for worker nodes in production. Public subnets are often used for load balancer-facing nodes or to simplify bootstrapping.
- Consider using Managed Node Groups or EKS Fargate for simplified node lifecycle management.
- After creating the cluster, you may want to run `aws eks update-kubeconfig --name <cluster>` to configure local kubectl access, or use tools like `eksctl` or `kubernetes` provider resources for advanced workflows.
