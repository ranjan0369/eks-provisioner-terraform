resource "aws_eks_cluster" "eks" {
	name     = "my-eks-cluster"
	role_arn = var.cluster_role_arn

	vpc_config {
		subnet_ids         = var.subnet_ids
		security_group_ids = [var.cluster_sg_id]
	}

	tags = {
		Name = "my-eks-cluster"
	}
}

resource "aws_eks_node_group" "node_group" {
	cluster_name    = aws_eks_cluster.eks.name
	node_group_name = "eks-node-group"
	node_role_arn   = var.node_role_arn
	subnet_ids      = var.subnet_ids

	scaling_config {
		desired_size = 2
		max_size     = 3
		min_size     = 1
	}

	instance_types = ["t2.medium"]

	disk_size = 30

	# launch_template {
	# 	id      = aws_launch_template.eks_node_lt.id
	# 	version = "$Latest"
	# }

	tags = {
		Name = "eks-node-group"
	}
}

# resource "aws_launch_template" "eks_node_lt" {
# 	name_prefix   = "eks-node-lt-"
# 	image_id      = data.aws_eks_node_group_ami.id
# 	instance_type = "t2.medium"
# 	block_device_mappings {
# 		device_name = "/dev/xvda"
# 		ebs {
# 			volume_size = 30
# 			volume_type = "gp2"
# 			delete_on_termination = true
# 		}
# 	}
# }

# data "aws_eks_node_group_ami" "default" {
# 	cluster_name = aws_eks_cluster.eks.name
# 	node_group_name = "eks-node-group"
# }

variable "cluster_role_arn" {}
variable "node_role_arn" {}
variable "subnet_ids" { type = list(string) }
variable "cluster_sg_id" {}
