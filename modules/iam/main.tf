data "aws_iam_policy_document" "eks_assume_role" {
	statement {
		actions = ["sts:AssumeRole"]
		principals {
			type        = "Service"
			identifiers = ["eks.amazonaws.com"]
		}
	}
}

resource "aws_iam_role" "eks_cluster_role" {
	name               = "eksClusterRole"
	assume_role_policy = data.aws_iam_policy_document.eks_assume_role.json

	tags = {
		Name = "eks-cluster-role"
	}
}

resource "aws_iam_role_policy_attachment" "eks_cluster_AmazonEKSClusterPolicy" {
	role       = aws_iam_role.eks_cluster_role.name
	policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

resource "aws_iam_role_policy_attachment" "eks_cluster_AmazonEKSServicePolicy" {
	role       = aws_iam_role.eks_cluster_role.name
	policy_arn = "arn:aws:iam::aws:policy/AmazonEKSServicePolicy"
}

data "aws_iam_policy_document" "eks_node_assume_role" {
	statement {
		actions = ["sts:AssumeRole"]
		principals {
			type        = "Service"
			identifiers = ["ec2.amazonaws.com"]
		}
	}
}

resource "aws_iam_role" "eks_node_role" {
	name               = "eksNodeRole"
	assume_role_policy = data.aws_iam_policy_document.eks_node_assume_role.json

	tags = {
		Name = "eks-node-role"
	}
}

resource "aws_iam_role_policy_attachment" "eks_node_AmazonEKSWorkerNodePolicy" {
	role       = aws_iam_role.eks_node_role.name
	policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}

resource "aws_iam_role_policy_attachment" "eks_node_AmazonEC2ContainerRegistryReadOnly" {
	role       = aws_iam_role.eks_node_role.name
	policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

resource "aws_iam_role_policy_attachment" "eks_node_AmazonEKS_CNI_Policy" {
	role       = aws_iam_role.eks_node_role.name
	policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}

resource "aws_iam_group" "eks_admin" {
  name = "eks_admin"
}

resource "aws_iam_user" "dev1" {
  name = "dev1"
}

resource "aws_iam_user" "dev2" {
  name = "dev2"
}

resource "aws_iam_group_membership" "eks_admin_membership" {
  name  = "eks_admin_membership"
  users = [
    aws_iam_user.dev1.name,
	aws_iam_user.dev2.name
  ]
  group = aws_iam_group.eks_admin.name
}

resource "aws_iam_role" "eks_admin_role" {
  name = "EKSAdminRole"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          AWS = "*"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_policy" "assume_eks_admin_role" {
  name = "AssumeEKSAdminRolePolicy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = "sts:AssumeRole"
        Resource = aws_iam_role.eks_admin_role.arn
      }
    ]
  })
}

resource "aws_iam_group_policy_attachment" "eks_admin_group_attach" {
  group      = aws_iam_group.eks_admin.name
  policy_arn = aws_iam_policy.assume_eks_admin_role.arn
}

# Attach EKS-specific permissions only
resource "aws_iam_role_policy_attachment" "eks_cluster_policy" {
  role       = aws_iam_role.eks_admin_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

resource "aws_iam_role_policy_attachment" "eks_read_ecr" {
  role       = aws_iam_role.eks_admin_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

resource "kubernetes_config_map" "aws_auth" {
  metadata {
    name      = "aws-auth"
    namespace = "kube-system"
  }

  data = {
    mapRoles = yamlencode([
      {
        rolearn  = aws_iam_role.eks_admin_role.arn
        username = "eks-admin"
        groups   = ["system:masters"]
      }
    ])
  }
}