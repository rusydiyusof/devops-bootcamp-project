resource "aws_s3_bucket" "fp_bucket" {
  bucket = "devops-bootcamp-terraform-rusydiyusof"
  tags = {
    Name = "devops-bootcamp-terraform-rusydiyusof"
  }
}

resource "aws_s3_bucket_versioning" "versioning_fp_bucket" {
  bucket = aws_s3_bucket.fp_bucket.id
  versioning_configuration {
    status = "Enabled"
  }
}