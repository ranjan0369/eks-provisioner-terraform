# Automatically create the IAM OIDC provider for EKS if it does not exist
resource "aws_iam_openid_connect_provider" "eks" {
	url = module.eks.cluster_oidc_issuer_url
	client_id_list = ["sts.amazonaws.com"]
	thumbprint_list = ["9e99a48a9960b14926bb7f3b02e22da0ecd3e13a"] # Default thumbprint for EKS OIDC, update if needed
}

data "aws_iam_openid_connect_provider" "eks" {
	url = module.eks.cluster_oidc_issuer_url
	depends_on = [aws_iam_openid_connect_provider.eks]
}
terraform {
		backend "s3" {
			bucket  = "terraform-staging-state-file369"
			key     = "eks/terraform.tfstate"
			region  = "us-east-1"
			encrypt = true
		}
	required_version = ">= 1.3.0"
	required_providers {
		aws = {
			source  = "hashicorp/aws"
			version = ">= 5.0"
		}
		helm = {
			source  = "hashicorp/helm"
			version = ">= 2.0"
		}
		kubernetes = {
			source  = "hashicorp/kubernetes"
			version = ">= 2.0"
		}
	}
}

provider "aws" {
	region = "us-east-1"
}

provider "helm" {
	kubernetes = {
		config_path = "~/.kube/ranjan-devops-kubeconfig"
		host                   = module.eks.cluster_endpoint
		cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)
		# token                  = module.eks.cluster_token
	}
}

provider "kubernetes" {
	config_path = "~/.kube/ranjan-devops-kubeconfig"
	host                   = module.eks.cluster_endpoint
	cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)
	# token                  = module.eks.cluster_token
}

module "vpc" {
	source = "./modules/vpc"
}

module "iam" {
	source = "./modules/iam"
}

module "security" {
	source = "./modules/security"
	vpc_id = module.vpc.eks_vpc_id
}

module "eks" {
	source           = "./modules/eks"
	cluster_role_arn = module.iam.eks_cluster_role_arn
	node_role_arn    = module.iam.eks_node_role_arn
	subnet_ids       = module.vpc.eks_subnet_ids
	cluster_sg_id    = module.security.eks_cluster_sg_id
}

# --- ALB Ingress Controller (AWS Load Balancer Controller) ---
# This will auto-provision an Application Load Balancer for ingress resources in EKS.
resource "helm_release" "aws_load_balancer_controller" {
  name       = "aws-load-balancer-controller"
  repository = "https://aws.github.io/eks-charts"
  chart      = "aws-load-balancer-controller"
  namespace  = "kube-system"
  version    = "1.7.1"

  set = [
	{
	  name  = "clusterName"
	  value = module.eks.cluster_name
	},
	{
	  name  = "serviceAccount.create"
	  value = "false"
	},
	{
	  name  = "serviceAccount.name"
	  value = "aws-load-balancer-controller"
	},
	{
	  name  = "region"
	  value = "us-east-1"
	},
	{
	  name  = "vpcId"
	  value = module.vpc.eks_vpc_id
	}
  ]

  depends_on = [module.eks]
}

# --- IAM Policy and Service Account for AWS Load Balancer Controller ---
data "aws_iam_policy_document" "alb_controller" {
	statement {
		effect = "Allow"
		actions = [
			"ec2:CreateSecurityGroup",
			"ec2:CreateTags",
			"ec2:AuthorizeSecurityGroupIngress",
			"ec2:AuthorizeSecurityGroupEgress",
			"ec2:RevokeSecurityGroupIngress",
			"ec2:RevokeSecurityGroupEgress",
			"ec2:DeleteSecurityGroup",
			"ec2:DescribeSecurityGroups",
			"ec2:DescribeRouteTables",
			"ec2:DescribeAccountAttributes",
			"ec2:DescribeAddresses",
			"ec2:DescribeAvailabilityZones",
			"ec2:DescribeInternetGateways",
			"ec2:DescribeVpcs",
			"ec2:DescribeSubnets",
			"ec2:DescribeSecurityGroups",
			"ec2:DescribeInstances",
			"ec2:DescribeNetworkInterfaces",
			"ec2:DescribeTags",
			"ec2:GetCoipPoolUsage",
			"ec2:DescribeCoipPools",
			"elasticloadbalancing:*",
			"iam:CreateServiceLinkedRole",
			"cognito-idp:DescribeUserPoolClient",
			"acm:ListCertificates",
			"acm:DescribeCertificate",
			"iam:ListServerCertificates",
			"iam:GetServerCertificate",
			"waf-regional:GetWebACL",
			"waf-regional:GetWebACLForResource",
			"waf-regional:AssociateWebACL",
			"waf-regional:DisassociateWebACL",
			"wafv2:GetWebACL",
			"wafv2:GetWebACLForResource",
			"wafv2:AssociateWebACL",
			"wafv2:DisassociateWebACL",
			"shield:GetSubscriptionState",
			"shield:DescribeProtection",
			"shield:CreateProtection",
			"shield:DeleteProtection",
			"shield:DescribeSubscription",
			"shield:ListProtections"
		]
		resources = ["*"]
	}
}

resource "aws_iam_policy" "alb_controller" {
	name   = "AWSLoadBalancerControllerIAMPolicy"
	policy = data.aws_iam_policy_document.alb_controller.json
}


resource "kubernetes_service_account" "alb_controller" {
	metadata {
		name      = "aws-load-balancer-controller"
		namespace = "kube-system"
		annotations = {
			"eks.amazonaws.com/role-arn" = aws_iam_role.alb_controller.arn
		}
		labels = {
			"app.kubernetes.io/name" = "aws-load-balancer-controller"
		}
	}
	depends_on = [module.eks]
}

resource "aws_iam_role" "alb_controller" {
	name = "alb-controller-sa-role"
	assume_role_policy = jsonencode({
		Version = "2012-10-17"
		Statement = [{
			Effect = "Allow"
			Principal = {
				Federated = data.aws_iam_openid_connect_provider.eks.arn
			}
			Action = "sts:AssumeRoleWithWebIdentity"
			Condition = {
				StringEquals = {
					"${replace(data.aws_iam_openid_connect_provider.eks.url, "https://", "")}:sub" = "system:serviceaccount:kube-system:aws-load-balancer-controller"
				}
			}
		}]
	})
	tags = {
		Name = "alb-controller-sa-role"
	}
}

resource "aws_iam_role_policy_attachment" "alb_controller_attach" {
	role       = aws_iam_role.alb_controller.name
	policy_arn = aws_iam_policy.alb_controller.arn
}

# --- EBS CSI Driver Controller ---
resource "helm_release" "ebs_csi_driver" {
	name       = "aws-ebs-csi-driver"
	repository = "https://kubernetes-sigs.github.io/aws-ebs-csi-driver"
	chart      = "aws-ebs-csi-driver"
	namespace  = "kube-system"
	version    = "2.30.0"

	set = [
		{
			name  = "controller.serviceAccount.create"
			value = "false"
		},
		{
			name  = "controller.serviceAccount.name"
			value = "ebs-csi-controller-sa"
		}
	]

	depends_on = [module.eks]
}


# --- IAM Policy and Service Account for EBS CSI Controller ---
data "aws_iam_policy_document" "ebs_csi" {
	statement {
		effect = "Allow"
		actions = [
			"ec2:CreateSnapshot",
			"ec2:AttachVolume",
			"ec2:DetachVolume",
			"ec2:ModifyVolume",
			"ec2:DescribeAvailabilityZones",
			"ec2:DescribeInstances",
			"ec2:DescribeSnapshots",
			"ec2:DescribeTags",
			"ec2:DescribeVolumes",
			"ec2:DescribeVolumesModifications",
			"ec2:CreateTags",
			"ec2:DeleteTags",
			"ec2:CreateVolume",
			"ec2:DeleteVolume",
			"ec2:DescribeVolumeStatus"
		]
		resources = ["*"]
	}
}

resource "aws_iam_policy" "ebs_csi" {
	name   = "AmazonEBSCSIDriverPolicy"
	policy = data.aws_iam_policy_document.ebs_csi.json
}


resource "kubernetes_service_account" "ebs_csi_controller" {
	metadata {
		name      = "ebs-csi-controller-sa"
		namespace = "kube-system"
		annotations = {
			"eks.amazonaws.com/role-arn" = aws_iam_role.ebs_csi_controller.arn
		}
		labels = {
			"app.kubernetes.io/name" = "ebs-csi-controller"
		}
	}
	depends_on = [module.eks]
}

resource "aws_iam_role" "ebs_csi_controller" {
	name = "ebs-csi-controller-sa-role"
	assume_role_policy = jsonencode({
		Version = "2012-10-17"
		Statement = [{
			Effect = "Allow"
			Principal = {
				Federated = data.aws_iam_openid_connect_provider.eks.arn
			}
			Action = "sts:AssumeRoleWithWebIdentity"
			Condition = {
				StringEquals = {
					"${replace(data.aws_iam_openid_connect_provider.eks.url, "https://", "")}:sub" = "system:serviceaccount:kube-system:ebs-csi-controller-sa"
				}
			}
		}]
	})
	tags = {
		Name = "ebs-csi-controller-sa-role"
	}
}

resource "aws_iam_role_policy_attachment" "ebs_csi_attach" {
	role       = aws_iam_role.ebs_csi_controller.name
	policy_arn = aws_iam_policy.ebs_csi.arn
}
