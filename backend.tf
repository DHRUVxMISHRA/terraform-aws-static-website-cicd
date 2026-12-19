terraform {
  backend "s3" {
    bucket       = "my-terraform-state-bucket-dhruv"
    key          = "dev/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}