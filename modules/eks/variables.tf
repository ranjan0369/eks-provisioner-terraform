variable "cluster_role_arn" {
    description = "The ARN of the EKS cluster role"
}
variable "node_role_arn" {
    description = "The ARN of the EKS node role"
}
variable "subnet_ids" {
    description = "The subnet IDs for the EKS cluster"
    type        = list(string)
}
variable "cluster_sg_id" {
    description = "The security group ID for the EKS cluster"
    type        = string
}