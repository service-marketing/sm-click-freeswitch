output "repository_url" {
  value = aws_ecr_repository.freeswitch.repository_url
}

output "image_tag_parameter" {
  value = aws_ssm_parameter.image_tag.name
}
