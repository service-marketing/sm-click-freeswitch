terraform {
  required_version = ">= 1.6"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0.0"
    }
  }

  # Bucket escolhido no init: terraform init -backend-config="bucket=<bucket-de-state-da-conta>"
  backend "s3" {
    bucket         = "escolhido-no-terraform-init"
    key            = "sm-click-freeswitch/state/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-state-lock"
  }
}

# Credenciais pela cadeia padrão da AWS (variáveis de ambiente da pipeline); nunca em tfvars
provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Service     = "sm-click-freeswitch"
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  }
}

# Imagem base do FreeSWITCH consumida pelo build do sm-click-sip-server
resource "aws_ecr_repository" "freeswitch" {
  name                 = var.repository_name
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }
}

resource "aws_ecr_lifecycle_policy" "freeswitch" {
  repository = aws_ecr_repository.freeswitch.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Remove untagged images after 1 day"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 1
        }
        action = { type = "expire" }
      },
      {
        # Tags do fork são a versão sem prefixo (ex.: 1.1.0-alpha.12)
        rulePriority = 2
        description  = "Keep last 10 version images"
        selection = {
          tagStatus      = "tagged"
          tagPatternList = ["*"]
          countType      = "imageCountMoreThan"
          countNumber    = 10
        }
        action = { type = "expire" }
      }
    ]
  })
}

# Última tag publicada; o build do sm-click-sip-server lê daqui a imagem base
resource "aws_ssm_parameter" "image_tag" {
  name        = "/sm-click-freeswitch/${var.environment}/image-tag"
  description = "Tag da imagem do sm-click-freeswitch publicada por último no ECR"
  type        = "String"
  value       = "none"

  # A pipeline grava a tag a cada push; o Terraform só cria o parâmetro
  lifecycle {
    ignore_changes = [value]
  }
}
