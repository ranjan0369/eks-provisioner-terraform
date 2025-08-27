resource "aws_security_group" "eks_cluster_sg" {
	name        = "eks-cluster-sg"
	description = "EKS cluster security group"
	vpc_id      = var.vpc_id

	ingress {
		description = "Allow worker nodes to communicate with control plane"
		from_port   = 443
		to_port     = 443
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
		Name = "eks-cluster-sg"
	}
}

variable "vpc_id" {}
