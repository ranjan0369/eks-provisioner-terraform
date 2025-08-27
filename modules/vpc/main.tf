resource "aws_vpc" "eks_vpc" {
	cidr_block           = "10.0.0.0/16"
	enable_dns_hostnames = true
	enable_dns_support   = true

	tags = {
		Name = "eks-vpc"
	}
}

resource "aws_subnet" "eks_subnet" {
	count                   = 2
	vpc_id                  = aws_vpc.eks_vpc.id
	cidr_block              = cidrsubnet(aws_vpc.eks_vpc.cidr_block, 8, count.index)
	availability_zone       = element(["us-east-1a", "us-east-1b"], count.index)
	map_public_ip_on_launch = true

	tags = {
		Name = "eks-subnet-${count.index}"
		"kubernetes.io/role/internal-elb" = "1"
		"kubernetes.io/role/elb" = "1"
	}
}

resource "aws_internet_gateway" "eks_igw" {
	vpc_id = aws_vpc.eks_vpc.id

	tags = {
		Name = "eks-igw"
	}
}

resource "aws_route_table" "eks_public_rt" {
	vpc_id = aws_vpc.eks_vpc.id

	route {
		cidr_block = "0.0.0.0/0"
		gateway_id = aws_internet_gateway.eks_igw.id
	}

	tags = {
		Name = "eks-public-rt"
	}
}

resource "aws_route_table_association" "eks_public_rt_assoc" {
	count          = 2
	subnet_id      = aws_subnet.eks_subnet[count.index].id
	route_table_id = aws_route_table.eks_public_rt.id
}
