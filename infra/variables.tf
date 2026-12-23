variable "environment" {
  description = "Ambiente (dev ou prd)"
  type        = string
}

variable "region" {
  description = "Região AWS"
  type        = string
  default     = "us-east-1"
}

variable "repository_name" {
  description = "Nome do repositório no ECR; a pipeline passa o mesmo valor usado no push (secret ECR_REPOSITORY)"
  type        = string
  default     = "sm-click-freeswitch"
}
