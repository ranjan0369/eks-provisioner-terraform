output "cluster_endpoint" {
  value = aws_eks_cluster.eks.endpoint
}
output "cluster_certificate_authority_data" {
  value = aws_eks_cluster.eks.certificate_authority[0].data
}
output "cluster_name" {
  value = aws_eks_cluster.eks.name
}
output "cluster_oidc_issuer_url" {
  value = aws_eks_cluster.eks.identity[0].oidc[0].issuer
}