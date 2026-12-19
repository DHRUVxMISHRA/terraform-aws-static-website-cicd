variable "aws_region" {
  description = "The AWS region to create resource in."
  type = string
  default = "us-east-1"
}

variable "bucket_name"{
    default = "project-bucket-001"
}