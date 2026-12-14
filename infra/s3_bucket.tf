terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

# Configure the AWS Provider
provider "aws" {
  region = "eu-central-1"
}


# Creating s3-bucket
resource "aws_s3_bucket" "example" {
  bucket = "cdebite-data-platform-raw"

}
